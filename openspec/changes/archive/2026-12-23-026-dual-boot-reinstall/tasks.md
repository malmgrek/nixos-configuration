# Tasks

## 1. Backup to the other machine

- [x] 1.1 In `hosts/spyridon`, declare the whole home as the protected set with
  an exclusion list for regenerable data (caches, trash, build output, virtual
  machine images; `Downloads` kept), retire `targets.local`, and add one target
  for the other machine's dedicated backup account over sftp at
  `herostratos.local` (design decisions 12, 13).
  Validation: `nix-instantiate --eval --strict --json -I nixos-config=./hosts/spyridon -E 'let c = (import <nixpkgs/nixos> {}).config.backups; in { inherit (c) paths exclude targets; }'`

- [x] 1.2 Make root reach that host with a dedicated key only: declare an SSH
  client entry for `herostratos.local` naming the key file and refusing other
  identities. Document beside the restore drill how the key is created and what
  the other machine's own configuration must give its dedicated account; the key itself is never in this repository.
  Validation: `nix-instantiate --eval --strict -I nixos-config=./hosts/spyridon -E '(import <nixpkgs/nixos> {}).config.programs.ssh.extraConfig' | grep -q 'IdentitiesOnly yes'`

- [x] 1.3 Extend `tests/backups.nix`: the client declares an exclusion whose
  fixture file must be absent from the copy, and the server holds a dedicated
  account to sftp inside a chroot, asserting that a shell is refused, that only
  the chroot is visible, and that a copy still succeeds.
  Validation: `nix-build tests/backups.nix --no-out-link`

- [x] 1.4 Extend `restore/README.md` for the grown set: how to survey the home
  directory's sizes before settling exclusions, and how to choose manifest
  entries under every top-level folder kept, so a wrongly excluded folder fails
  the drill.
  Validation: `grep -n 'every top-level folder' restore/README.md`

## 2. Layout and boot modules

- [x] 2.1 Add one file pinning disko and lanzaboote to release tarballs with
  hashes (design decision 7).
  Validation: `nix-instantiate --eval --strict -E 'builtins.mapAttrs (_: p: builtins.pathExists p) (import ./pins.nix)'`

- [x] 2.2 Add the disko layout module: a device option, a 1 GB EFI partition, a
  600 GB LUKS partition holding ext4 at `/`, the rest left unpartitioned, and a
  16 GB swap file in `swapDevices` (design decisions 1–4).
  Validation: `nix-instantiate --eval --strict -E 'let c = (import <nixpkgs/nixos/lib/eval-config.nix> { modules = [ ((import ./pins.nix).disko + "/module.nix") ./disk-layout.nix { diskLayout.device = "/dev/vda"; } ]; }).config; in { root = c.fileSystems."/".fsType; swap = map (s: s.size) c.swapDevices; }'`

- [x] 2.3 Add the Secure Boot module: lanzaboote replacing systemd-boot, its key
  bundle at a fixed path, and `sbctl` installed (design decisions 5, 6).
  Validation: `nix-instantiate --eval --strict -E 'let c = (import <nixpkgs/nixos/lib/eval-config.nix> { modules = [ ./secure-boot.nix { fileSystems."/".device = "none"; } ]; }).config.boot; in { lanzaboote = c.lanzaboote.enable; systemdBoot = c.loader.systemd-boot.enable; }'`

- [x] 2.4 Add `hosts/rehearsal`: the layout on `/dev/vda`, the Secure Boot and
  backups modules with the same target and exclusions as `spyridon`, one user,
  and nothing of the desktop (design decision 8).
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/rehearsal`

## 3. Rehearsal runner and runbook

- [x] 3.1 Add the rehearsal runner script: a fresh sparse virtual disk, OVMF
  firmware with Secure Boot and Microsoft's keys from a pristine variables
  copy, an installer image argument, and this repository shared read-only
  (design decisions 9, 10).
  Validation: `./install/rehearse.sh --dry-run nixos.iso | grep -q -- '-drive'`

- [x] 3.2 Write the runbook's first pass: apply the layout, create keys, install
  the rehearsal host, enroll keys keeping Microsoft's, boot under Secure Boot,
  and restore and verify the manifest's sample from the other machine. Every step
  states its check (design decisions 6, 11, 15).
  Validation: `awk '/^- \[ \]/{s++} /Check:/{c++} END{exit !(s>0 && s==c)}' install/RUNBOOK.md`

- [x] 3.3 Write the runbook's second pass: apply the layout, install the
  rehearsal host, install Ubuntu into the free space with its own encryption,
  and boot both under Secure Boot. Every step states its check.
  Validation: `awk '/^- \[ \]/{s++} /Check:/{c++} END{exit !(s>0 && s==c)}' install/RUNBOOK.md`

- [x] 3.4 Write the runbook's real-install section: the pre-wipe gate (push,
  full read-back, cold drill), confirming the disk's `by-id` model and size,
  firmware setup mode and key enrollment, the firmware password, the install,
  the full restore and Ubuntu. Every step states its check.
  Validation: `awk '/^- \[ \]/{s++} /Check:/{c++} END{exit !(s>0 && s==c)}' install/RUNBOOK.md && grep -n 'by-id' install/RUNBOOK.md`

## 4. Switch spyridon to the new layout

- [x] 4.1 Import the layout and Secure Boot modules in `hosts/spyridon` on
  `/dev/nvme0n1`, and remove the filesystems, LUKS device and swap from its
  hardware configuration. Done only once the rehearsal has passed and right
  before the wipe; after it, the old disk is never switched to this
  configuration (design decision 14). Building the whole system confirms the
  change set still holds together.
  Validation: `nixos-rebuild build -I nixos-config=./hosts/spyridon && nix-build tests/backups.nix --no-out-link`

- [x] 4.2 Refuse hibernation: disallow it and hybrid sleep in systemd's sleep
  settings, and remove the Hibernate entries from the power menu and the i3
  bindings, so the swap file never receives an image the next boot discards.
  Validation: `nix-instantiate --eval --strict -I nixos-config=./hosts/spyridon -E '(import <nixpkgs/nixos> {}).config.systemd.sleep.settings.Sleep' && ! grep -rn -i hibernat i3.nix utils/rofi-power-menu.nix`

## Workflow follow-up

- Create the dedicated key and authorize it in the account the other machine's
  configuration declares, forced to sftp, as `restore/README.md` describes.
- Initialize the other machine's repository by hand, seed the full copy, and
  read it back with `check --read-data`.
- Write the big manifest by hand on the drill media and run the cold restore
  drill against the other machine.
- Run rehearsal pass 1, then pass 2, recording anything the runbook got wrong
  as a fix to the runbook before the real install.
- Push this repository, then apply task 4.1 and follow the runbook's
  real-install section.
- Archive the change after the project's review requirements are satisfied.

## Unreconciled
