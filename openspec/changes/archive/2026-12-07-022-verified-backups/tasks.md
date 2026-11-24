# Tasks

## 1. Declaration and one target

- [x] 1.1 Add a module declaring the protected set as one list of paths plus a
  list of exclusions, and generating one `services.restic.backups` entry per
  declared target from that single list. Start the protected set at the
  operator's secrets only, and declare one target on a local path.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.2 Declare the path the repository passphrase is read from, without the
  value, so a machine missing the file produces failing units rather than
  copies nobody can open. The runtime behaviour is asserted by task 3.4; this
  task only places the declaration.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.3 Place the mechanism's local cache at an explicitly declared path
  rather than its default under the running user's home, so its growth is a
  stated choice on a filesystem with little room.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.4 Declare retention and prune counts as named options with starting
  values, so changing them is an edit to one place rather than to each target.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.5 Give each target its own systemd unit with no ordering or requirement
  between targets, so an unreachable target cannot stop the others. The
  multi-target behaviour is asserted by task 3.2.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.6 Declare no timer for any target, so each copy is started by the
  operator (design decision 13), and drop the bench's timer override, which
  this makes redundant.
  Validation: `nix-instantiate --eval -I nixos-config=./hosts/spyridon -E '(import <nixpkgs/nixos> {}).config.systemd.timers ? restic-backups-local' | grep -qx false && nix-build tests/backups.nix --no-out-link`

## 2. Verification script

- [x] 2.1 Add a backend-agnostic POSIX shell script taking a repository
  location, a password file and a manifest; it restores to a temporary
  directory and requires every file the manifest names to be restored with
  its checksum, exiting non-zero on any missing or differing file or an empty
  manifest. Files the manifest does not name are allowed (design decision
  11). It reads nothing from this repository. Give it a `--self-test` mode
  that builds a throwaway repository and asserts both a passing and a
  deliberately mismatched manifest, so the comparison itself is checked
  rather than assumed.
  Validation: `nix-shell -p restic --run './<script> --self-test'`

- [x] 2.2 Document beside the script how the operator writes the manifest for
  the secrets-only protected set: names and checksums authored by hand rather
  than generated from the declaration in task 1.1, so a wrong declaration
  fails the comparison instead of agreeing with it, with at least one stable
  file under every declared path. The manifest itself is kept outside this
  repository (design decision 11); writing it is under Workflow follow-up.
  Validation: `grep -n 'every declared path' restore/README.md`

- [x] 2.3 Document the cold restore drill beside the script: external media,
  the mechanism's program, the paper passphrase, the manifest, and the script
  invocation. Verify the documented invocation matches the script's actual
  usage string; performing the drill needs external media and the operator, so
  it is listed under Workflow follow-up rather than checked here.
  Validation: `./<script> --help`

## 3. Verification bench

- [x] 3.1 Add `tests/backups.nix` as a `runNixOSTest` that builds to a
  derivation, with a client node importing the module from task 1.1 and a
  second node serving an `sftp` target. Assert that a snapshot of literal
  fixture files restores byte-for-byte through the script from task 2.1, with
  expectations written in the test rather than read from the module.
  Validation: `nix-build tests/backups.nix --no-out-link`

- [x] 3.2 Extend the bench to make one target unreachable and assert that the
  failure is reported, that the remaining targets still receive their copies,
  and that a target never attempted reads differently from one whose last
  attempt failed.
  Validation: `nix-build tests/backups.nix --no-out-link`

- [x] 3.3 Extend the bench to restore from a node that imports none of this
  configuration, using only the repository location, the passphrase and the
  mechanism's program.
  Validation: `nix-build tests/backups.nix --no-out-link`

- [x] 3.4 Extend the bench to assert that a missing passphrase file makes the
  unit fail and report, rather than produce a copy that cannot be opened.
  Validation: `nix-build tests/backups.nix --no-out-link`

- [x] 3.5 Extend the bench to assert that a wrong protected set fails the
  comparison, and that an empty one is refused when the configuration is
  evaluated (design decision 12), so the bench demonstrably catches the
  declaration error it exists to catch.
  Validation: `nix-build tests/backups.nix --no-out-link`

## 4. Freshness

- [x] 4.1 Add the command that reports, per target, the age since its last successful copy,
  distinguishing a target never attempted from one whose last attempt failed. It
  reads outcome stamps the units write, not the repository (design decision
  14).
  Extend the bench's absent-target subtest (task 3.2), which so far reads the
  distinction from systemd properties the operator never sees, to read it from
  this command instead.
  Validation: `./backup-age.sh --state-dir /nonexistent local | grep -qi never && nix-build tests/backups.nix --no-out-link`

- [x] 4.2 Add the block to `config/i3status-rs/config.toml` that runs the
  command from task 4.1. Seeing it on the bar needs a display and a restarted
  status daemon, so that part cannot stand alone; this task checks the block is
  present and the command it names exists.
  Validation: `grep -A3 backup config/i3status-rs/config.toml`

## 5. Integration

- [x] 5.1 Confirm the whole change builds and the bench still passes.
  Validation: `nixos-rebuild build -I nixos-config=./hosts/spyridon && nix-build tests/backups.nix --no-out-link`

## Workflow follow-up

- Generate the repository passphrase, place the password file by hand, and
  write the paper copy for storage at a second address. Operator action on a
  secret; no task can do it and no check can confirm the paper exists.
- Initialize each target's repository once by hand (`sudo restic-<target> init`
  with its media attached; design decision 15), then seed the first real copy.
- Run copies by hand: mount the drive, then
  `sudo systemctl start restic-backups-<target>.service`.
- Write the manifest by hand as `restore/README.md` describes and keep it, with
  a copy of `restore/verify.sh`, on the drill media. It names files in the
  protected set, so it never enters this repository.
- Perform the cold restore drill from external media against the real
  repository, using only the paper passphrase and the script. Until this
  succeeds, the capability's last requirement means nothing here is believed to
  be protected.
- Now and then, check each real repository's integrity with
  `sudo restic-<target> check --read-data`, as `restore/README.md` describes;
  the drill reads only the latest snapshot.
- Grow the protected set beyond secrets only after that drill has succeeded,
  in the later migration change.
- Archive the change after the project's review requirements are satisfied.

## Unreconciled
