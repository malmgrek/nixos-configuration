# Proposal

## Why

The system's inputs are not recorded in the repository. nixpkgs comes from
root's channels, and emacs-overlay is an unpinned `master` tarball, so one
commit builds different systems on different days. A flake with a committed
lock records every input: an update becomes a commit that can be diffed and
reverted, and the runbook loses its manual channel steps.

## What Changes

- A plain `flake.nix` and `flake.lock` with `nixosConfigurations` for
  `spyridon` and `rehearsal`. No flake framework.
- Inputs: nixpkgs on the current release, nixpkgs-unstable, disko,
  lanzaboote and nix-index-database. These replace root's channels and
  `pins.nix`, which is deleted. emacs-overlay is dropped as unused.
- nix-index, with a prebuilt database input, replaces command-not-found,
  whose database ships only in channels.
- **BREAKING** Channels are switched off on the built system. `<nixpkgs>`
  resolves to the locked nixpkgs, and `nix-channel` is no longer the way to
  update.
- **BREAKING** Building, installing and evaluating go through the flake.
  `install/RUNBOOK.md`, the hand-run tests, and the task-validation rule in
  `openspec/config.yaml` follow.
- Supersedes decision 7 of 026, which chose pinned tarballs because the
  repository had no flake.

Out of scope:
- Project `shell.nix` files elsewhere; they are fixed if they break.
- Project flakes exposing source to jailed agents: a separate `agent-jail`
  change.
- Upgrading nixpkgs: the first lock reproduces today's revisions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This changes how the system is built, not what it does, so the change
sets `skip_specs: true`.

## Impact

- New: `flake.nix`, `flake.lock`. Removed: `pins.nix`.
- Changed: `overlays.nix`, `disk-layout.nix`, `secure-boot.nix`, `common.nix`,
  `home/doom-emacs.nix`, `tests/trusted-users.nix`, `install/RUNBOOK.md`,
  `README.md`, `openspec/config.yaml`.
- Open change 018 gives validation commands in the channel form; they are
  translated when it resumes.
- Root's channels are removed by hand after the first switch.
