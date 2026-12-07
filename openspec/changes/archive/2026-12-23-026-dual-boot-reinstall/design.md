# Design

## Decisions

| # | Decision | Why |
| - | -------- | --- |
| 1 | disko declares the layout; one module, imported by the rehearsal host and by `spyridon` | The rehearsal only proves something if the install repeats it. A declaration applied twice cannot drift the way a hand-typed sequence of partitioning commands can. |
| 2 | 1 GB shared EFI partition, 600 GB LUKS partition holding ext4, the rest left without a partition | Two bootloaders and several signed NixOS generations share the EFI partition; 260 MB caps generations today. Without hibernation, LVM's only job would be a swap volume. |
| 3 | Swap is a 16 GB file declared in `swapDevices`, not a partition | It lives inside the encrypted filesystem with no layer of its own, and its size is an edit rather than a repartition. |
| 4 | Ubuntu's region is left unpartitioned and Ubuntu's own installer creates its partitions | disko never claims space it does not format, so a later rebuild cannot touch Ubuntu, and Ubuntu's installer keeps its supported path. |
| 5 | lanzaboote replaces plain systemd-boot; keys are the operator's own, enrolled with Microsoft's kept | NixOS boot files are signed with keys the operator holds. Ubuntu's shim is signed by Microsoft's key, so removing that key would stop Ubuntu booting. |
| 6 | Keys are created on the target before `nixos-install`, so the first install already signs | One configuration serves install and every later rebuild. The upstream two-step order (install unsigned, then switch) is the fallback if the rehearsal shows the first install cannot sign. |
| 7 | disko and lanzaboote come from one file pinning each to a release tarball and hash | The repository uses channels. A pinned tarball needs no flake and no new tool; updating is an edit of a tag and a hash. |
| 8 | A `rehearsal` host: the layout, boot and backups modules and a user, nothing of the desktop | It downloads little, fits the 24 GB free on the machine, and exercises exactly the modules the install depends on. |
| 9 | The rehearsal VM boots OVMF firmware with Secure Boot and Microsoft's keys, from a script in the repository | Secure Boot, key enrollment and Ubuntu's shim are only exercised on firmware that enforces them; a script makes every run start from the same firmware state. |
| 10 | The rehearsal runs in two passes, each on a fresh virtual disk | The disk space on the machine cannot hold Ubuntu and a real data restore at once. Pass 1: layout, NixOS, Secure Boot, restore. Pass 2: layout, NixOS, Ubuntu beside it. |
| 11 | The rehearsal restores the drill manifest's files, the user's chosen sample of the home | Restoring from the real repository exercises the real path, credential and passphrase. The whole set is proven instead by a full read-back; the cold drill proves the manifest's sample end to end. |
| 12 | One target: the other machine over SSH, as `herostratos.local` through mDNS, into a dedicated account its SSH server holds to sftp inside a root-owned folder | mDNS is already enabled here. A key forced to sftp in the operator's own account could still read that home and rewrite its own login settings; a chrooted account set in the server's configuration leaves a stolen key only the encrypted repository. On a network that drops mDNS, root's SSH maps the name to the other machine's address by hand for that day and the entry is removed on return; accepted because the address is the one network-specific fact, the entry still pins the key and host key, and a declared address would break on every other network. |
| 13 | The protected set is the whole home with regenerable data excluded | A path list that must name every important folder loses whatever it forgets; an exclusion list can only lose what it names. Settled from the size survey: the list lives in `backup-set.nix`, and its bare names match at any depth, so agent homes and projects are covered. |
| 14 | `spyridon` keeps today's filesystems until one late task switches it to the layout module | The running machine must keep evaluating to its real disk until the wipe; after that task, it is installed, never switched, from the old disk. |
| 15 | The runbook lives in `install/`, beside the rehearsal runner, as a checklist with a check for every step | The install is run once, under pressure, possibly from another screen; a step without a stated check is a step that can be silently skipped. |
| 16 | NixOS's firmware boot entry and Ubuntu's line in NixOS's menu are made by hand, once, at install | lanzaboote registers no firmware entry and has no option for another system's loader, and Ubuntu's install takes over the fallback path, so without them NixOS is unreachable after Ubuntu. Accepted because both persist across rebuilds (checked in the rehearsal and the install), an Ubuntu update that puts itself first is undone with one `efibootmgr -o`, and the firmware's boot menu still reaches either system. |
| 17 | The plain copy on an encrypted external disk (`restore/README.md`) is made by hand, outside the backup mechanism: not a target, no freshness display, its exclusions a hand-kept copy of `backup-set.nix`'s | It was a one-off second copy before the wipe, verified by hand against the manifest. Making the external disk a target is the deferred work the proposal names; until then this copy carries none of the mechanism's guarantees. |

## Context

See `proposal.md` — Why. Constraints that shape the approach:

- The repository is channel-based and pinned; nothing here uses flakes.
- 24 GB is free on the machine that runs the rehearsal; the real data set is
  about 80 GB.
- The 022 module already maps one path set over named targets, keeps its cache
  explicit, records each run's outcome, and refuses an empty declaration. This
  change adds a target and grows the set; it does not alter that mechanism.

## Goals / Non-Goals

**Goals:**

- Every step of the real install has been run once on a virtual machine, or is
  a named step only real hardware can take.
- The wipe cannot start from a backup that has not been read back.

**Non-Goals:**

- Automating the real install end to end. It runs once; a checklist with checks
  is cheaper to trust than a script nobody else has run.
- A hermetic test of the rehearsal. It restores real data over the network
  from a real host, which no sandboxed test reaches.

## Reaching the built system

- **Layout.** A module declares `disko.devices`; a reader greps `disko.devices`.
  On `spyridon`, after the switch task, it also generates the `fileSystems` and
  LUKS entries that `hardware-configuration.nix` holds today. Removing it leaves
  a host with no root filesystem, which fails evaluation rather than booting
  wrongly.
- **Boot.** A module sets `boot.lanzaboote` and turns `systemd-boot` off; grep
  `lanzaboote`. It makes the installed boot files signed. Without it the
  machine still boots, but only with Secure Boot disabled in the firmware.
- **Swap.** `swapDevices` names the file; nothing else declares swap, so its
  absence means no swap, not a different one.
- **Backups.** `backup-set.nix` declares the home path, its exclusions and the
  target, imported by `hosts/spyridon` and by the rehearsal host so both use
  the same set; grep `backups.targets`. The key and the passphrase stay files this
  repository names and never holds.
- **Rehearsal.** `hosts/rehearsal` and a runner script; neither is imported by
  `spyridon`, so removing them changes nothing that is installed.

## Risks / Trade-offs

- **lanzaboote's first install cannot sign** → decision 6's fallback, settled by
  the first rehearsal pass before any real step depends on it.
- **Ubuntu's installer will not encrypt only the free space** → pass 2 finds out;
  the runbook then records the manual steps that worked, or the change stops.
- **The real firmware enrolls keys differently from OVMF** → a runbook step with
  its own check (`sbctl status` reports Secure Boot enabled and the operator's
  keys enrolled) before Ubuntu is installed.
- **disko formats the wrong disk** → the configuration names the kernel device of
  the only NVMe slot, keeping the drive's serial number out of this published
  repository, and a runbook step confirms the device's `by-id` model and size
  before the layout is applied.
- **The other machine holds the only full copy during the reinstall** → the wipe
  gate requires a full read-back and a cold drill against it first; the
  retired stick still holds the secrets.
- **The exclusion list drops something wanted** → the manifest lists files
  under every top-level folder kept, so a wrongly excluded folder fails the
  drill rather than the reinstall.

## Migration Plan

1. Backup: grow the set, add the target, seed it, read it back, run the drill.
2. Rehearsal: pass 1, then pass 2, each recorded in the runbook.
3. Push the repository; switch `spyridon` to the layout module.
4. Real install from the runbook; restore; install Ubuntu into the free space.

Rollback before step 4 is reverting commits; nothing on the disk has changed.
After step 4 there is no rollback but the restore, which is why steps 1 and 2
gate it.

## Open Questions

- The Ubuntu release, named in the runbook as the latest LTS at rehearsal time.
