# Proposal

## Why

NixOS has a quarter of the disk and a nearly full root filesystem, while an
unused Windows holds half of it; future work also needs Ubuntu. A reinstall
fixes both, but wipes the only copy of the operator's home, so the data must be
backed up, and the reinstall proven, before the disk is touched.

## What Changes

- The protected set grows to the whole home minus regenerable data, copied to
  the operator's other machine over SSH with a key limited to file transfer.
- **BREAKING**: the secrets-only removable target is retired, as it cannot hold
  the grown set. Its repository stays readable but is no longer updated.
- The disk layout becomes a declaration: a shared EFI partition, an encrypted
  NixOS partition with a swap file, and space left for Ubuntu's installer.
- NixOS boots under Secure Boot with its own signed boot files, beside an
  Ubuntu booting through its vendor-signed loader.
- A rehearsal host and a runbook: layout, boot and a real restore are rehearsed
  in a virtual machine first, and the runbook records every step, including
  those only the real hardware can take.

## Capabilities

### New Capabilities

- `machine-install`: how this machine's disk is laid out, how it boots, and
  what must be shown before it is reinstalled.

### Modified Capabilities

- `backups`: targets include a host reached over SSH, a restore from it names
  the operator's own way in, and the manual-copy requirement's reason no
  longer assumes removable media.

## Impact

`backups.nix`, `hosts/spyridon`, a rehearsal host, layout and boot modules,
pinned external sources for both, and a runbook. Out of scope: the external
drive as a target, as it is not at hand (a plain copy made on it by hand, outside
the mechanism, is documented but is not a target: design decision 17); a copy away from the machine, still
deferred as `backups` states; configuring Ubuntu, which belongs to work.
