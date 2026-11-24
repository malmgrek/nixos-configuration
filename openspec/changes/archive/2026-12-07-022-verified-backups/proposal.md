# Proposal

## Why

This configuration reproduces the system but not the data: `dotfiles` leaves
state and data directories outside its reach, and nothing else claims them. The
machine holds the only copy of its irreplaceable files, and the disk work this
machine needs puts that copy at risk first.

## What Changes

- A `backups` capability: one declared set of paths, replicated to every
  configured target.
- Targets as a set, identified by repository URL, so a local directory and an
  SSH host are one mechanism.
- `restic` via `services.restic.backups`; the passphrase comes from a root-only
  file this repository names but never contains.
- Copies run on the operator's command, one per target, with no schedule:
  the targets are removable media, attached at no regular time.
- Per-target freshness on the status bar, because a copy nobody remembers to
  run reports nothing.
- A `runNixOSTest` bench driving real units but asserting against hand-written
  fixtures, and one backend-agnostic verification script shared by the bench and
  a cold restore from external media.

## Capabilities

### New Capabilities

- `backups`: which data is protected, where copies go, and what must be
  demonstrated before the protection is believed.

### Modified Capabilities

None. `dotfiles` already names data directories as beyond its reach and accepts
that boundary; this change does not move it.

## Impact

A new module, the first `tests/` entry that boots a machine, a block in
`config/i3status-rs/config.toml`, and `restic` as a dependency.

Out of scope, with reasons: the concrete path list, which starts at secrets and
grows as the procedure earns trust; retention and check cadences, which need a
real repository to size; a copy away from the machine, deferred because no
such target is available yet, and with it append-only remotes, which only
protect that copy; growing the protected set and migrating this machine, with
a large external drive and a laptop reached over SSH as targets and the
mounting of those drives, a later change that builds on this one; and the
disk-space work, a separate problem this change precedes.
