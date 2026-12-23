# Tasks

## 1. The flake

- [x] 1.1 Add `flake.nix` with five inputs (design decisions 1 and 2; task 1.5
  adds a sixth): nixpkgs on `nixos-26.11` and nixpkgs-unstable on `nixpkgs-unstable`, plus disko
  `v1.13.0`, lanzaboote `v1.2.0` and emacs-overlay, the last three as
  `flake = false`. Define `nixosConfigurations.spyridon` and `.rehearsal`
  through `lib.nixosSystem`, passing `specialArgs.inputs`. Run `git add -N
  flake.nix`. Lock nixpkgs to the running revision
  `1fbe61b5b2777efca71359c92e61e1a638760997` and nixpkgs-unstable to
  `1e69be93f90631933f1b6cb823bc985c152d2575` (decision 4), and `git add -N
  flake.lock`.
  Validation: `nix flake metadata --json | jq -r '.locks.nodes.nixpkgs.locked.rev, .locks.nodes."nixpkgs-unstable".locked.rev' && a=$(sha256sum flake.lock) && nix flake lock && [ "$a" = "$(sha256sum flake.lock)" ] && echo LOCK-UNCHANGED` -- expect the two revisions above, and an unchanged lock. Not `git diff`: an intent-to-add file always differs from the index.

- [x] 1.2 Make `overlays.nix` a function of `inputs`. `unstable` imports
  `inputs.nixpkgs-unstable` with `system = super.stdenv.hostPlatform.system`,
  and emacs-overlay is imported from `inputs.emacs-overlay`. `common.nix` takes
  `inputs` and passes it.
  Validation: `nix eval --raw .#nixosConfigurations.spyridon.config.system.build.toplevel.drvPath && ! grep -n '<nixpkgs-unstable>\|fetchTarball' overlays.nix`

- [x] 1.3 Point `disk-layout.nix` at `inputs.disko + "/module.nix"`, and
  `secure-boot.nix` at `inputs.lanzaboote`, for both the module file and
  `import ... { inherit pkgs; }`. Delete `pins.nix`. If disko fails in pure
  evaluation, take the fallback in design.md's Risks and record it there.
  Validation: `! test -e pins.nix && ! grep -rn 'pins.nix' --include='*.nix' . && nix eval --raw .#nixosConfigurations.rehearsal.config.system.build.toplevel.drvPath && nix eval --raw .#nixosConfigurations.spyridon.config.system.build.toplevel.drvPath`

- [x] 1.4 Set `nix.channel.enable = false` in `common.nix`, with a one-line
  comment that the flake now supplies `<nixpkgs>` (decision 5). Then build,
  and compare against the running system.
  Validation: `nix eval .#nixosConfigurations.spyridon.config.nix.nixPath && nixos-rebuild build --flake .#spyridon && nix store diff-closures "$(readlink -f /nix/var/nix/profiles/system)" "$(readlink -f ./result)"` -- expect `nixpkgs=flake:nixpkgs` in the path. The closure should change only in the nixpkgs `source`, the system's version label, and command-not-found's removal (task 1.5 replaces it). Anything else means a module evaluates differently: stop and report. Not `/run/current-system`: `diff-closures` reads it as a flake path, and inside the jail it is a directory, not a link.

- [x] 1.5 Add nix-index-database as a sixth `flake = false` input and import its
  `nixos-module.nix` in `common.nix` (design decision 9), so nix-index with a
  prebuilt database replaces command-not-found.
  Validation: `nix eval --json .#nixosConfigurations.spyridon.config.programs --apply 'p: [ p.nix-index.enable p.command-not-found.enable ]' && nixos-rebuild build --flake .#spyridon && nix store diff-closures "$(readlink -f /nix/var/nix/profiles/system)" "$(readlink -f ./result)"` -- expect `[true,false]`, and the closure as in 1.4 plus `nix-index`, `nix-index-with-full-db` and its database `index-x86_64` (about 108 MiB). That the hint appears when an unknown command is typed needs the switched system; see Workflow follow-up.

- [x] 1.6 Remove emacs-overlay (design decision 10): its input in `flake.nix`,
  its line and comment in `overlays.nix`, and the commented `emacsUnstable`
  hint in `home/doom-emacs.nix`. Re-lock.
  Validation: `! grep -rn 'emacs-overlay\|emacsUnstable\|emacsGit' --include='*.nix' . && ! grep -q emacs-overlay flake.lock && nixos-rebuild build --flake .#spyridon && nix store diff-closures "$(readlink -f /nix/var/nix/profiles/system)" "$(readlink -f ./result)"` -- expect the same closure diff as 1.5: no emacs or vterm entry. Any emacs entry means the overlay was in use: stop and report.

## 2. Checks and rules

- [x] 2.1 Rewrite `tests/trusted-users.nix` so that it evaluates the host as
  `(builtins.getFlake (toString ../.)).nixosConfigurations.spyridon.extendModules { modules = [ module ]; }`
  (decision 7). Keep its cases unchanged. Change its header command to
  `nix-instantiate --eval --strict tests/trusted-users.nix | grep -v false | grep -q true`,
  which fails on an evaluation error where the old one passed.
  Validation: `nix-instantiate --eval --strict tests/trusted-users.nix | grep -v false | grep -q true && echo CHECK-PASSES && ! (nix-instantiate --eval --strict -E 'throw "x"' 2>/dev/null | grep -v false | grep -q true) && echo ERROR-FAILS` -- the second half proves an erroring evaluation no longer passes.

- [x] 2.2 Replace the task-validation rule's command in `openspec/config.yaml`
  with `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`,
  and `nixos-rebuild build --flake .#<host>` where a build is needed. Add that a
  new file must be `git add -N`'d before the flake sees it (decision 8). Leave
  the `operations` section untouched.
  Validation: `grep -n 'nixosConfigurations' openspec/config.yaml && ! grep -n "nixpkgs/nixos" openspec/config.yaml && openspec validate 027-flake-migration`

## 3. Documentation

- [x] 3.1 Update `README.md`'s install and rebuild instructions to
  `nixos-rebuild switch --flake ~/NixOS --sudo` (decision 6) and `nix flake
  update` for upgrades, and drop the `/etc/nixos` symlink step.
  Validation: `grep -n -- '--flake' README.md && ! grep -n '/etc/nixos' README.md`

- [x] 3.2 Update the rehearsal passes in `install/RUNBOOK.md`: build the disko
  script, install and run `nixos-rebuild boot` from the flake. Flakes are
  enabled per shell through `NIX_CONFIG` for the bare `nix build` and
  `nix flake metadata` steps; `nixos-install --flake` and
  `nixos-rebuild --flake` enable them on their own. Note
  the `path:/repo` fallback from design.md's Risks. These commands need the
  VM, so they are proven on the next rehearsal, not here.
  Validation: `! sed -n '/^## Real install/q;p' install/RUNBOOK.md | grep -n 'nixos-config=\|<nixpkgs/nixos>\|NIXOS_CONFIG'`

- [x] 3.3 Update the real-install section of `install/RUNBOOK.md`. The disko
  script and `nixos-install --flake /root/NixOS#spyridon` replace the
  channel-adding step. The post-restore step rebuilds with `--flake` instead of
  re-adding channels, and its check no longer lists channels. The gate's build
  check uses `nixos-rebuild build --flake .#spyridon`. These need the real
  machine and cannot be run here.
  Validation: `! grep -n 'nix-channel\|nixos-config=\|<nixpkgs/nixos>' install/RUNBOOK.md`

- [x] 3.4 Add a "Nix in coding projects" subsection to `README.md` under "AI
  development tools", just before "Desktop environment". It states that jailed
  sessions and every local user can read the whole store, and gives two habits.
  First, a project's Nix files live in `nix/` and are entered as a path flake
  (`use flake path:./nix`, `nix develop path:./nix`); a root flake or `?dir=nix`
  copies every tracked file, and a classic `shell.nix` is fine if it never
  refers to project files. Second, project paths are strings set by the shell
  (`path_add PYTHONPATH src` in `.envrc`, or `$(git rev-parse --show-toplevel)`
  in a `shellHook`), never path literals in Nix strings. One clause adds that
  nixpkgs comes from the project's own `nix/flake.lock`, not `<nixpkgs>`,
  which follows the system and moves with it. Keep the section short.
  Validation: `grep -n 'Nix in coding projects' README.md && grep -n 'path:./nix' README.md && grep -n 'flake.lock' README.md && awk '/^#### Nix in coding projects/{a=NR} /^### Desktop environment/{d=NR} END{exit !(a && d && a<d)}' README.md`

## Workflow follow-up

- The operator switches from an unjailed terminal with
  `nixos-rebuild switch --flake ~/NixOS --sudo`. If `--sudo` is unknown, use
  `sudo nixos-rebuild switch --flake ~/NixOS` and correct README.md. Then, in a
  new login shell, check that `echo $NIX_PATH`, `nix-instantiate --find-file
  nixpkgs` and `nix registry list | grep nixpkgs` resolve to the locked
  revision, and that `command -v nix-channel` prints nothing. Typing `cowsay`
  should print nix-index's hint naming the package.
- After the switch, `nix-build tests/backups.nix --no-out-link` still passes,
  through the flake-supplied `<nixpkgs>`.
- Once the new generation has been used for a while, remove root's channel
  profile and its link (`sudo rm -r /nix/var/nix/profiles/per-user/root/channels* /root/.nix-defexpr/channels`) and run
  `sudo nix-collect-garbage -d`.
- Archive after the audit.

## Unreconciled
