# Design

## Decisions

1. **One plain `flake.nix`**, listing its five inputs, with a
   `nixosConfigurations` entry per host, each naming its directory under
   `hosts/`. No flake-parts and no per-system helper:
   there is one platform and two hosts.
2. **disko, lanzaboote and nix-index-database are `flake = false` inputs.**
   Each is imported from its source tree, so the first two build exactly as
   today, and none of their own inputs enter our lock.
3. **Inputs reach modules as `specialArgs.inputs`.** `disk-layout.nix` and
   `secure-boot.nix` need them in `imports`, which `_module.args` cannot feed.
4. **The first lock reproduces the running system**: nixpkgs at the running
   system's revision, nixpkgs-unstable at the unstable channel's revision, disko
   and lanzaboote at today's tags. The switch then changes only what decisions
   5 and 9 add.
5. **`nix.channel.enable = false`** in `common.nix`. With `lib.nixosSystem`
   setting `nixpkgs.flake.source`, `NIX_PATH` and the flake registry both resolve
   `nixpkgs` to the locked revision.
6. **`nixos-rebuild switch --flake ~/NixOS --sudo`** is the day-to-day command.
   The hostname picks the configuration. Evaluation runs as the operator, so the
   root-owned-checkout question never comes up.
7. **The hand-run tests read the flake** through `builtins.getFlake` and
   `extendModules`. `tests/trusted-users.nix`'s command now fails on empty
   output, because a flake adds ways for evaluation to error.
8. **The task-validation rule in `openspec/config.yaml`** names the flake
   attribute instead of `<nixpkgs/nixos>`, and says that a new file must be
   `git add -N`'d before a flake sees it.
9. **nix-index replaces command-not-found**, through nix-index-database's
   NixOS module imported in `common.nix`. command-not-found reads a database
   that ships only inside a channel, so NixOS drops it once channels are off.
10. **emacs-overlay is dropped.** The configuration takes plain `emacs` and,
    from the Emacs package set, only `vterm`; both evaluate identically without
    the overlay, and Doom installs every other package itself. Kept, it would
    be a lock input that changes nothing.

## Context

Four files read inputs from outside the repository today:

- `overlays.nix` reads `<nixpkgs-unstable>` and the emacs-overlay `master`
  tarball.
- `disk-layout.nix` and `secure-boot.nix` read `pins.nix`.
- Every host reads `<nixpkgs>` implicitly, through `nixos-rebuild`.

The running system is nixpkgs `1fbe61b5`; root's unstable channel is at
`1e69be93`. Nix is 2.35, with `nix-command` and `flakes` already enabled.

## What this makes true of the built system

- `nix eval .#nixosConfigurations.spyridon.config.nix.channel.enable` is
  `false`. `nix-channel` is gone from the system path, and `$NIX_PATH` reads
  `nixpkgs=flake:nixpkgs`.
- `nix-instantiate --find-file nixpkgs` and `nix registry list` both resolve
  to the store path of the nixpkgs revision in `flake.lock`. A reader greps
  `flake.lock` for the revision, and `nix.channel` in `common.nix` for why
  channels are gone.
- `pkgs.unstable` comes from the locked nixpkgs-unstable. Grep
  `inputs.nixpkgs-unstable` in `overlays.nix`.
- If `nix.channel.enable = false` were removed, the system would still build
  from the flake, but `NIX_PATH` would again list channel paths that no longer
  exist, so `<nixpkgs>` would stop resolving for classic `nix-shell`.
- `programs.nix-index.enable` is true and `programs.command-not-found.enable`
  false, both set by nix-index-database's module; grep `nix-index-database` in
  `common.nix`. Its database is pinned by that input's own file, so it moves
  only on `nix flake update`. Without the import, an unknown command just
  fails, with no hint.
- The flake source is copied into the world-readable store at every build.
  This is accepted because the repository is published and secrets are never
  tracked; ignored and untracked files are not copied.

## Decision notes

**`flake = false` (2).** lanzaboote's `default.nix` fetches crane and
rust-overlay by the hash in its own `flake.lock`, which pure evaluation allows.
Using lanzaboote as a flake would add crane, rust-overlay and git-hooks to our
lock and build `lzbt` against lanzaboote's nixpkgs unless every input is set
to follow ours. The comment in `secure-boot.nix` explaining why it imports the
module file directly still applies, and stays.

**`overlays.nix` becomes a function of `inputs`.** The unstable import must pass
`system = super.stdenv.hostPlatform.system`: pure evaluation has no
`builtins.currentSystem`, and a channel import never needed the argument.

**Reproducing the running revisions (4).** `flake.nix` names the branches
(`nixos-26.11`, `nixpkgs-unstable`) so that `nix flake update` advances them.
The first lock is pinned to today's revisions with `--override-input`. If the
override is recorded in a way a plain re-lock would undo, edit the lock by hand
to the same revisions. Either way the check is that `nix flake lock` leaves
`flake.lock` unchanged afterwards. `nix store diff-closures` from the system
profile (`readlink -f /nix/var/nix/profiles/system`) to `./result` then shows
only the nixpkgs `source`, the version label, and command-not-found replaced by
nix-index; anything else means a module now evaluates differently.

**Tests (7).** `tests/trusted-users.nix` imports the host through
`<nixpkgs/nixos>`, which can no longer supply `inputs`. It takes
`nixosConfigurations.spyridon.extendModules { modules = [ module ]; }` instead,
which keeps the property that the real host configuration is under test.
Its old command, `! (... | grep -q false)`, passed whenever evaluation printed
nothing, including on an error. Its new command, `... | grep -v false | grep -q
true`, passes only on output that contains no `false`.
`tests/backups.nix` only imports `<nixpkgs>` and the backups module, so it
works unchanged through `NIX_PATH`.

**The runbook.** The installer ISO needs
`--extra-experimental-features 'nix-command flakes'`. The disko script is built
from `.#nixosConfigurations.<host>.config.system.build.diskoScript`, and
`nixos-install --flake <dir>#<host>` replaces both channel steps. Root no
longer needs a second channel after the restore.

## Risks / Trade-offs

- [disko's `lib/default.nix` defaults its arguments from `<nixpkgs>`, which pure
  evaluation refuses if anything forces them] → Evaluating the rehearsal host is
  the first validation. If it fails, use disko's `nixosModules.disko` as a flake
  input that follows our nixpkgs.
- [A new module that has not been `git add`ed is silently missing from the
  build] → Rule 8; the build usually fails on the missing import anyway.
- [The rehearsal mounts the repository read-only over 9p, under another
  owner, and a git flake there may refuse or try to write] → Fall back to the
  `path:/repo` URL, which copies the directory without consulting git. The
  rehearsal pass decides which form the runbook keeps.
- [`--sudo` is new to `nixos-rebuild`] → If 26.11's `nixos-rebuild` lacks it,
  `sudo nixos-rebuild switch --flake ~/NixOS` is the form. The first switch
  shows which one works.
- [Open change 018 gives validation commands in the channel form, which stop
  evaluating once channels are gone] → They are translated when 018 resumes.

## Migration Plan

1. Write the flake, lock it, and prove `nixos-rebuild build --flake` and
   `diff-closures` against the running system.
2. `nixos-rebuild switch --flake`. In a new login shell, check `$NIX_PATH`,
   `nix-instantiate --find-file nixpkgs` and that `nix-channel` is gone.
3. Remove root's old channel profile and its link with
   `sudo rm -r /nix/var/nix/profiles/per-user/root/channels* /root/.nix-defexpr/channels`,
   then
   `sudo nix-collect-garbage -d`.

Rollback: boot or switch to the previous generation. Channels are not deleted
until step 3, so the channel workflow still works after a rollback taken
before step 3.
