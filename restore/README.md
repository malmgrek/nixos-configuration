# Cold restore drill

Proves a copy can be read with nothing from this machine or this repository's
configuration. Until it has succeeded against a target, that target is not
believed to protect anything.

## What you need

- **The repository**: the external media holding it.
- **The passphrase**: from the paper copy, typed by hand. Never from this
  machine.
- **restic**: any recent release, from a distro package, `nix-shell -p restic`
  or the upstream static binary.
- **`verify.sh` and the manifest**, kept on the drill media. The script needs
  only `sh`, restic and coreutils.

## The manifest

Written by hand and kept outside this repository, since it names files in the
protected set. Choose a few files that rarely change, at least one under
every declared path: for example a key under `~/.gnupg/private-keys-v1.d`, an
SSH private key and a handful of pass entries. Record each as plain `sha256sum`
prints it, without `-b` or `--tag`, with its absolute path:

    sha256sum /home/<user>/.ssh/id_ed25519 >> manifest

Files left out of the manifest are allowed in a restore; every file listed must
come back with its checksum. Re-record an entry only when you know why it
changed.

## The drill

On any Linux system, ideally one booted from external media:

    umask 077
    cat > /dev/shm/restic-pw          # type the paper passphrase, then Ctrl-D
    ./verify.sh /mnt/backup/restic /dev/shm/restic-pw ./manifest
    rm /dev/shm/restic-pw

`OK` means the drill passed. `MISMATCH`, or any restic error, means the target
is not protecting the set: find out why before trusting it or growing the set.

For a real recovery, follow the same steps as the drill, then
`restic -r <repository> --password-file /dev/shm/restic-pw restore latest --target /`.

## Integrity check

The drill restores only the latest snapshot. Now and then, read every byte of
each real repository from this machine, with its drive attached:

    sudo restic-<target> check --read-data
