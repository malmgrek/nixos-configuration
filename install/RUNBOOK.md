# Reinstall runbook

The reinstall as a checklist. Every step states its check; a step whose check
fails stops the run until the step, or this file, is fixed. Anything the
rehearsal shows to be wrong here is fixed in this file before the real
install.

`<user>` is the operator's account. The LUKS passphrase, the backup passphrase
(paper copy) and the firmware password are typed by hand and never written
down here.

## Before either pass

- [ ] Download the NixOS 26.11 minimal installer ISO and the latest Ubuntu LTS
  desktop ISO to `/var/tmp`.
  Check: `sha256sum` of each matches the checksum published beside it.

- [ ] Have the drill folder from the cold drill at hand: `~/restore-drill` with
  `manifest`, `verify.sh` and `drill_key`, the key authorized on the Mac.
  Check: `sftp -i ~/restore-drill/drill_key -o IdentitiesOnly=yes backup@herostratos.local <<< 'ls /'` lists `/spyridon`.

## Pass 1: layout, NixOS, Secure Boot, restore

Never start `restic-backups-mac` inside the VM: the VM holds the real target,
and a copy from it would land in the real repository.

- [ ] Start the VM from a fresh disk and pristine firmware:
  `install/rehearse.sh --share ~/restore-drill /var/tmp/<nixos-iso>`.
  Check: the OVMF logo appears and the NixOS ISO is refused or not offered,
  since Secure Boot is enforced and the ISO is unsigned.

- [ ] Put the firmware in setup mode: in the boot popup that follows the
  refused ISO, choose EFI Firmware Setup (Esc there only redraws it), then Device
  Manager → Secure Boot Configuration → Secure Boot Mode: Custom Mode →
  Custom Secure Boot Options → PK Options → Delete PK; F10, then reset. Microsoft's KEK and db stay.
  Check: the same page shows "Current Secure Boot State: Disabled".

- [ ] Boot the ISO and become root: `sudo -i`. To paste commands, set a
  throwaway password with `passwd nixos` and work from a host terminal:
  `ssh -p 10022 -o UserKnownHostsFile=/dev/null nixos@127.0.0.1`, then `sudo -i`.
  Check: the prompt is `[root@nixos:~]#`.

- [ ] Mount the shares:
  `mkdir /repo /share && mount -t 9p -o trans=virtio,version=9p2000.L,ro repo /repo && mount -t 9p -o trans=virtio,version=9p2000.L,ro share /share`.
  Check: `ls /repo/hosts/rehearsal /share/manifest` lists both.

- [ ] Apply the layout, typing a LUKS passphrase when asked:
  `"$(nix-build '<nixpkgs/nixos>' -A config.system.build.diskoScript -I nixos-config=/repo/hosts/rehearsal --no-out-link)"`.
  Check: `lsblk -f /dev/vda` shows a 1G vfat partition at `/mnt/boot`, a 600G
  `crypto_LUKS` partition holding `cryptroot` ext4 at `/mnt`, and
  `sfdisk --list-free /dev/vda` shows the remaining space free.

- [ ] Create the Secure Boot keys and place them for the install:
  `nix-shell -p sbctl --run 'sbctl create-keys' && mkdir -p /mnt/var/lib && cp -a /var/lib/sbctl /mnt/var/lib/`.
  Check: `ls /mnt/var/lib/sbctl/keys/db/db.key` exists.

- [ ] Install, setting root's password when asked:
  `NIXOS_CONFIG=/repo/hosts/rehearsal/default.nix nixos-install --root /mnt`.
  If the boot loader step cannot sign, record it here and fall back to
  upstream's order: install with `boot.lanzaboote.enable = false`, then switch.
  Check: it ends with `installation finished!` and
  `nixos-enter --root /mnt -c 'sbctl verify'` reports every
  `nixos-generation-*.efi` as signed.

- [ ] Set the user's password: `nixos-enter --root /mnt -c 'passwd <user>'`.
  Check: it prints `password updated successfully`.

- [ ] Enroll the keys, keeping Microsoft's:
  `chattr -i /sys/firmware/efi/efivars/KEK-* /sys/firmware/efi/efivars/db-*`,
  which the kernel sets to guard them, then
  `nix-shell -p sbctl --run 'sbctl enroll-keys --microsoft'`.
  Check: `nix-shell -p sbctl --run 'sbctl status'` shows `Setup Mode: Disabled`
  and `Vendor Keys: microsoft`.

- [ ] Give NixOS its own firmware boot entry; its boot loader registers none,
  and booting by the fallback path stops working once Ubuntu takes that path:
  `nix-shell -p efibootmgr --run "efibootmgr --create --disk /dev/vda --part 1 --label NixOS --loader '\EFI\systemd\systemd-bootx64.efi'"`.
  Check: the printed `BootOrder` starts with the `NixOS` entry's number.

- [ ] `poweroff`, then boot the installed system without the ISO:
  `install/rehearse.sh --resume --share ~/restore-drill`. From here a host
  terminal reaches it with `ssh -p 10022 -o UserKnownHostsFile=/dev/null <user>@127.0.0.1`.
  Check: the LUKS passphrase prompt appears, login as `<user>` works, and
  `sbctl status` shows `Secure Boot: Enabled`.

- [ ] Give root the drill key and the backup passphrase:
  `sudo -i`, `mkdir /share && mount -t 9p -o trans=virtio,version=9p2000.L,ro share /share`,
  `install -D -m 600 /share/drill_key /root/.ssh/backup_ed25519`,
  `install -d -m 700 /etc/restic && (umask 077; cat > /etc/restic/password)`,
  typing the paper passphrase, Enter, Ctrl-D.
  Check: `ssh backup@herostratos.local` (accepting the host key) is refused
  with `This service allows sftp connections only`.

- [ ] List the copies.
  Check: `restic-mac snapshots` lists the latest snapshot of `/home/<user>`.

- [ ] Verify the manifest against the copy:
  `cd /share && TMPDIR=/var/tmp nix-shell -p restic --run 'sh ./verify.sh sftp:backup@herostratos.local:/spyridon /etc/restic/password ./manifest'`.
  Check: it prints `OK: restore matches ./manifest`.

- [ ] Prove a tampered kernel is refused: overwrite one byte in the middle of the
  kernel the signed stub points to:
  `f=$(ls -t /boot/EFI/nixos/kernel-*.efi | head -1); printf x | dd of="$f" bs=1 seek=$(( $(stat -c%s "$f") / 2 )) conv=notrunc`,
  and reboot. The VM closes without a LUKS prompt; to read why, start it with
  `install/rehearse.sh --resume --hold`, wait out the network boot, choose EFI
  Internal Shell in the boot popup and run
  `fs0:\EFI\Linux\nixos-generation-<n>-<Tab>`.
  Check: the stub prints `Kernel hash does not match!` and
  `SECURITY_VIOLATION`.

## Pass 2: NixOS and Ubuntu side by side

- [ ] Repeat pass 1 from "Start the VM" through "boot the installed system",
  on a fresh disk and pristine firmware.
  Check: every check of those steps holds again.

- [ ] Record the NixOS partitions before Ubuntu: `sudo blkid /dev/vda1 /dev/vda2`.
  Check: two lines, a vfat and a `crypto_LUKS` UUID, noted for later.

- [ ] `poweroff`, then boot Ubuntu's ISO with Secure Boot enforced:
  `install/rehearse.sh --resume /var/tmp/<ubuntu-iso>`; OVMF tries the CD
  before the disk. If NixOS starts instead, unlock it, run
  `sudo systemctl reboot --firmware-setup` and choose the CD under Boot Manager.
  Check: the Ubuntu installer starts, and `mokutil --sb-state` in its terminal
  prints `SecureBoot enabled`.

- [ ] Install Ubuntu into the free space with its own encryption: manual
  partitioning, a new partition in the free space only, encrypted, mounted at
  `/`, and the existing EFI partition used at `/boot/efi` without formatting.
  If the installer cannot encrypt only the free space, record here the steps
  that worked, or stop the change.
  Check: after install, `lsblk -f` in Ubuntu shows its root on a
  `crypto_LUKS` partition in the former free space, and `blkid` gives the
  recorded UUIDs for `vda1` and `vda2`.

- [ ] Put NixOS first again and add Ubuntu to its menu: boot NixOS from the
  firmware boot menu, then as root read the two entries' numbers with
  `nix-shell -p efibootmgr --run efibootmgr`, run
  `nix-shell -p efibootmgr --run 'efibootmgr -o <NixOS>,<Ubuntu>'`, and
  `mkdir -p /boot/loader/entries && printf 'title Ubuntu\nefi /EFI/ubuntu/shimx64.efi\n' > /boot/loader/entries/ubuntu.conf`.
  Lanzaboote collects garbage only in its own files, so the entry survives
  rebuilds.
  Check: `efibootmgr` prints `BootOrder` starting with NixOS..

- [ ] Rebuild NixOS and confirm Ubuntu's loader and entry survive: mount the
  repository as in pass 1, then
  `nixos-rebuild boot -I nixos-config=/repo/hosts/rehearsal`, and reboot.
  Check: `/boot/EFI/ubuntu/shimx64.efi` and `ubuntu.conf` still exist, and
  NixOS's menu lists its generations and Ubuntu.

- [ ] Boot each system under Secure Boot from NixOS's menu.
  Check: NixOS boots by default and `sbctl status` shows
  `Secure Boot: Enabled`; Ubuntu chosen in the menu boots and
  `mokutil --sb-state` prints `SecureBoot enabled`.

## Real install

### The gate

The wipe starts only when every step here has passed in this sitting.

- [ ] Both rehearsal passes have passed, with every fix they needed in this
  file.
  Check: every box above is ticked.

- [ ] Apply tasks 4.1 and 4.2 and commit.
  Check: `nixos-rebuild build -I nixos-config=./hosts/spyridon` and
  `nix-build tests/backups.nix --no-out-link` both succeed.

- [ ] Push the repository after `tests/publishable.sh` and reading
  `git log -p origin/master..master`.
  Check: `git status -sb` no longer shows the branch ahead.

- [ ] Refresh the drill manifest's hashes from the live files, so the copy
  carries a manifest that matches it, then take a last copy: in
  `~/restore-drill`, first account for every line
  `sha256sum -c --quiet manifest` prints as a change you know of (stop on any
  you do not), then `cp manifest manifest.old`, then
  `sed 's/^[0-9a-f]*  //' manifest.old | while IFS= read -r f; do [ -f "$f" ] && sha256sum "$f"; done > manifest`,
  then `sudo systemctl start restic-backups-mac.service`.
  Check: `backup-age` shows `mac 0d` and `sudo restic-mac snapshots` lists a
  snapshot from today.

- [ ] Read the whole copy back: `sudo restic-mac check --read-data`.
  Check: it ends with `no errors were found`.

- [ ] Run the cold drill as `restore/README.md` describes, with the drill key
  and the paper passphrase.
  Check: `OK: restore matches ./manifest`.

- [ ] Note the internal disk's model and size from the running machine:
  `lsblk -d -o NAME,MODEL,SIZE,TRAN`, read on screen only.
  Check: `nvme0n1` is listed with a model and size, kept in mind for the
  install's disk confirmation.

- [ ] Write the NixOS ISO to the USB stick, identifying it first with
  `lsblk -d -o NAME,MODEL,SIZE,TRAN`:
  `sudo dd if=/var/tmp/<nixos-iso> of=/dev/<stick> bs=4M oflag=sync status=progress`.
  Check: the device written is the one whose model and size are the stick's,
  with `TRAN` `usb`.

### Firmware

- [ ] Set the firmware supervisor password.
  Check: reopening the firmware setup asks for it.

- [ ] In the firmware's Secure Boot page, reset to setup mode, which deletes
  only the platform key; not "clear all keys", which would also empty the
  revocation list (dbx) that sbctl does not restore. Keep Secure Boot enabled.
  Check: the page reports setup mode.

### Install

- [ ] Boot the stick from the firmware boot menu and become root: `sudo -i`.
  Check: `nix-shell -p sbctl --run 'sbctl status'` shows `Setup Mode: Enabled`.

- [ ] Confirm the target disk by its stable identity:
  `ls -l /dev/disk/by-id/ | grep -v part` and
  `lsblk -d -o NAME,MODEL,SIZE,TRAN`. Read the model and size on screen only;
  do not copy the serial anywhere.
  Check: `nvme0n1` shows the model and size noted at the gate, and is the
  only NVMe device; otherwise stop.

- [ ] Connect to the network (`nmcli device wifi connect <ssid> --ask`).
  Check: `ping -c1 cache.nixos.org` gets a reply.

- [ ] Fetch this repository from its public remote into `/root/NixOS`.
  Check: `git -C /root/NixOS log -1` shows the pushed commit carrying 4.1.

- [ ] Apply the layout, typing the LUKS passphrase:
  `"$(nix-build '<nixpkgs/nixos>' -A config.system.build.diskoScript -I nixos-config=/root/NixOS/hosts/spyridon --no-out-link)"`.
  Check: `lsblk -f /dev/nvme0n1` shows the 1G vfat at `/mnt/boot`, the 600G
  `crypto_LUKS` with `cryptroot` at `/mnt`, and the rest free.

- [ ] Create the Secure Boot keys and place them, as in pass 1.
  Check: `ls /mnt/var/lib/sbctl/keys/db/db.key` exists.

- [ ] Register the configuration's second channel, which the installer lacks,
  then install, setting root's password when asked:
  `nix-channel --add https://nixos.org/channels/nixpkgs-unstable nixpkgs-unstable && nix-channel --update nixpkgs-unstable`,
  then `NIXOS_CONFIG=/root/NixOS/hosts/spyridon/default.nix nixos-install --root /mnt`.
  Check: `installation finished!`, and `nixos-enter --root /mnt -c 'sbctl verify'`
  reports every `nixos-generation-*.efi` as signed.

- [ ] Set the user's password: `nixos-enter --root /mnt -c 'passwd <user>'`.
  Check: `password updated successfully`.

- [ ] Enroll the keys, keeping Microsoft's:
  `chattr -i /sys/firmware/efi/efivars/KEK-* /sys/firmware/efi/efivars/db-*`,
  which the kernel sets to guard them, then
  `nix-shell -p sbctl --run 'sbctl enroll-keys --microsoft'`. If sbctl warns
  about option ROMs, follow its advice rather than forcing.
  Check: `sbctl status` shows `Setup Mode: Disabled` and
  `Vendor Keys: microsoft`, and `ls -l /sys/firmware/efi/efivars/dbx-*` is
  not near-empty (several KB).

- [ ] Give NixOS its own firmware boot entry; its boot loader registers none,
  and booting by the fallback path stops working once Ubuntu takes that path:
  `nix-shell -p efibootmgr --run "efibootmgr --create --disk /dev/nvme0n1 --part 1 --label NixOS --loader '\EFI\systemd\systemd-bootx64.efi'"`.
  Check: the printed `BootOrder` starts with the `NixOS` entry's number.

- [ ] Reboot into the installed system and log in on a text console only,
  not a desktop session, until the restore and rebuild are done.
  Check: the LUKS prompt appears, the console login works, and
  `sbctl status` shows `Secure Boot: Enabled`.

### Restore

- [ ] Give root a new backup key and the passphrase:
  `sudo ssh-keygen -t ed25519 -N '' -f /root/.ssh/backup_ed25519 -C backup`,
  then on the Mac, as its admin, replace the old `backup` line in
  `/Users/backup/.ssh/authorized_keys` with
  `restrict,command="internal-sftp" ` and the new public key, and write
  `/etc/restic/password` from paper as in pass 1. On a network that drops
  mDNS (`getent hosts herostratos.local` prints nothing), read the Mac's
  address there with `ipconfig getifaddr en0` and give root's
  `/root/.ssh/config` a `Host herostratos.local` block with `HostName
  <mac-address>`, `HostKeyAlias herostratos.local`, `IdentityFile
  /root/.ssh/backup_ed25519` and `IdentitiesOnly yes`: the shared `Match`
  compares the substituted address, so it no longer picks the key.
  Check: `sudo ssh backup@herostratos.local` is refused with
  `This service allows sftp connections only`.

- [ ] Restore the whole home:
  `sudo restic-mac restore latest --host spyridon --target /`.
  Check: restic exits 0 without errors, and `ls -ln /home/<user>` shows the
  user's uid on the restored files.

- [ ] Verify against the manifest, now restored with the home:
  `cd ~/restore-drill && sudo env TMPDIR=/var/tmp nix-shell -p restic --run 'sh ./verify.sh sftp:backup@herostratos.local:/spyridon /etc/restic/password ./manifest'`.
  Check: `OK: restore matches ./manifest`.

- [ ] Give root the second channel again, since nixos-install copies only
  `nixos`, and rebuild from the restored checkout:
  `sudo nix-channel --add https://nixos.org/channels/nixpkgs-unstable nixpkgs-unstable`,
  then `sudo nix-channel --update` of all channels (naming one fails on the
  `nixos` channel the install copied in), then
  `sudo nixos-rebuild switch -I nixos-config=/home/<user>/NixOS/hosts/spyridon`.
  Check: `sudo nix-channel --list` names both channels, the rebuild succeeds and the desktop session starts after logging in again.

- [ ] On the Mac, remove the drill key's line.
  Check: `sudo awk '{print $NF}' /Users/backup/.ssh/authorized_keys` prints
  only `backup`.

### Ubuntu

- [ ] Record the NixOS partitions before Ubuntu:
  `sudo blkid /dev/nvme0n1p1 /dev/nvme0n1p2`.
  Check: two lines, a vfat and a `crypto_LUKS` UUID, noted for later.

- [ ] Boot Ubuntu's stick, written beforehand or now over the NixOS one as
  above, and install it into the free space exactly as pass 2 recorded.
  Check: `blkid` gives the recorded UUIDs for `nvme0n1p1` and `nvme0n1p2`,
  and Ubuntu's root is on its own `crypto_LUKS` partition.

- [ ] Put NixOS first again and add Ubuntu to its menu: boot NixOS from the
  firmware boot menu, then as root read the two entries' numbers with
  `nix-shell -p efibootmgr --run efibootmgr`, run
  `nix-shell -p efibootmgr --run 'efibootmgr -o <NixOS>,<Ubuntu>'`, and
  `mkdir -p /boot/loader/entries && printf 'title Ubuntu\nefi /EFI/ubuntu/shimx64.efi\n' > /boot/loader/entries/ubuntu.conf`.
  Lanzaboote collects garbage only in its own files, so the entry survives
  rebuilds.
  Check: `efibootmgr` prints `BootOrder` starting with NixOS..

- [ ] Rebuild NixOS once, reboot, and boot each system from NixOS's menu.
  Check: after the rebuild `/boot/EFI/ubuntu/shimx64.efi` and `ubuntu.conf`
  still exist, NixOS boots by default under Secure Boot, and Ubuntu chosen in
  the menu boots with `mokutil --sb-state` printing `SecureBoot enabled`.

- [ ] Take the first copy from the new install:
  `sudo systemctl start restic-backups-mac.service`.
  Check: `backup-age` shows `mac 0d`.
