# Cold restore drill

Proves a copy can be read with nothing from this machine or this repository's
configuration. Until it has succeeded against a target, that target is not
believed to protect anything.

## What you need

- **The repository**: the external media holding it, or a host target's
  `sftp:` URL. The host takes keys only, so a machine without this one's
  backup key is reached by having the host's administrator put that machine's
  key in the backup account's `authorized_keys`, as for this one.
- **The passphrase**: from the paper copy, typed by hand. Never from this
  machine.
- **restic**: any recent release, from a distro package, `nix-shell -p restic`
  or the upstream static binary.
- **`verify.sh` and the manifest**, kept on the drill media. The script needs
  only `sh`, restic and coreutils.

## The manifest

Written by hand and kept outside this repository, since it names files in the
protected set. It is a realistic sample of the copy, not the whole of it, and
the drill restores only the files it lists, so it must fit in memory on the
drill system. Choose files that rarely change:

- the irreplaceable ones: SSH private keys, the GnuPG keys under
  `~/.gnupg/private-keys-v1.d` and the whole password store;
- a few whole directories of real work, such as a project under `~/Code` and a
  folder under `~/Documents`;
- when a declared path is a whole home directory, at least one file under
  every top-level folder kept, so a folder lost to a wrong exclusion fails the
  drill.

Record each as plain `sha256sum` prints it, without `-b` or `--tag`, with its
absolute path:

    sha256sum /home/<user>/.ssh/id_ed25519 >> manifest
    find /home/<user>/.password-store -type f -exec sha256sum {} + >> manifest

Every file listed must come back with its checksum. Re-record an entry only
when you know why it changed; before a wipe, the runbook re-records them all
that way, once each difference is accounted for.

## The drill

On any Linux system, ideally one booted from external media:

    umask 077
    cat > /dev/shm/restic-pw          # type the paper passphrase, then Ctrl-D
    ./verify.sh <repository> /dev/shm/restic-pw ./manifest
    rm /dev/shm/restic-pw

`OK` means the drill passed. `MISMATCH`, or any restic error, means the target
is not protecting the set: find out why before trusting it or growing the set.

For a real recovery, follow the same steps as the drill, then
`restic -r <repository> --password-file /dev/shm/restic-pw restore latest --target /`.

## Integrity check

The drill restores only the manifest's files from the latest snapshot. Now and then, read every byte of
each real repository from this machine, with its target reachable:

    sudo restic-<target> check --read-data

## Settling exclusions

Before growing the set to a whole home directory, see where its size goes, and
exclude only what regenerates (caches, trash, build output, virtual machine
images):

    du -h -d1 ~ | sort -h | tail -20
    du -h -d1 ~/.local/share | sort -h | tail -10

## A host target

Root reaches a host target with one key of its own. On the host, that key logs
in to a dedicated account the host's SSH server holds to sftp inside a
root-owned folder, so a stolen key reaches only the encrypted repository.
Once, on this machine:

    sudo ssh-keygen -t ed25519 -N '' -f /root/.ssh/backup_ed25519 -C backup

On the host, its own configuration declares the account and confines it; for
the Mac that is its nix-darwin configuration and the run-book section on the
backup target. Whatever the host, it must give the account:

- key-only SSH, held by the SSH server to sftp inside a root-owned folder
  (`ForceCommand internal-sftp`, `ChrootDirectory`, forwarding and terminals
  off), with only the repository folder writable;
- this machine's public key in its `authorized_keys`, prefixed
  `restrict,command="internal-sftp" `, so the key stays held to sftp if the
  server's block is ever lost;
- no way to unlock the host's disk, and no file-sharing access.

Then, on this machine, accept the host's key and create the repository:

    sudo sftp backup@herostratos.local   # answer yes; `ls /` shows only spyridon
    sudo restic-<target> init

`sudo ssh backup@herostratos.local id` must be refused with "This service
allows sftp connections only".

## A plain copy on an encrypted disk

A second copy that needs no restic: the home as plain files, made with
`rsync` using the exclusions in `backup-set.nix`, in a LUKS partition
labelled `usbbackup` on an external disk, in a folder named after the user.
Its passphrase is kept on paper like the repository's, not in the password
store it protects.

To read it, find the disk with `lsblk -o NAME,SIZE,TRAN,FSTYPE,LABEL`, then:

```sh
sudo cryptsetup open /dev/disk/by-label/usbbackup usbbackup
sudo mkdir -p /mnt/usbbackup
sudo mount -o ro /dev/mapper/usbbackup /mnt/usbbackup
ls -A /mnt/usbbackup/<user>
```

`-o ro` keeps browsing from changing it. Leave the folder before closing:

```sh
cd ~ && sudo umount /mnt/usbbackup && sudo cryptsetup close usbbackup && sync
```

To refresh it, mount it without `-o ro`, close the browsers and mail client,
then copy with the backup's exclusions written as an rsync list (a leading
`/` anchors a pattern at the home; the rest match at any depth):

```sh
sudo rsync -aHAX --delete --info=progress2 --exclude-from=<list> ~/ /mnt/usbbackup/<user>/
```

`--delete` touches only the user's folder, so other folders on the disk stay.
Verify it as the drill does, with the manifest's paths moved under the mount
point and compared against the same check run on the live home: files
changed since the manifest fail identically in both.
