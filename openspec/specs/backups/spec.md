# backups Specification

## Purpose

States what this configuration protects of the operator's data, where copies of
it live, and what has to be demonstrated before that protection is believed.
What this repository builds is reproducible from this repository; the data this
capability covers is not.

Every copy currently lives in the same place as the machine. A copy that
outlives the machine is deferred to a later change, because no target away from
the machine is available yet; until then, losing the machine and its
surroundings together loses every copy.

## Requirements

### Requirement: The protected set is declared

The configuration SHALL name every path whose contents are copied, so that what
is protected is answerable by reading the declaration rather than by inspecting
a copy. A path absent from the declaration SHALL NOT be copied, and a path
present in it SHALL be copied to every target.

#### Scenario: A path joins the protected set

- **WHEN** a path is added to the declaration
- **THEN** the next copy to every configured target contains it, with no other
  edit to the configuration

#### Scenario: Nothing is protected by accident

- **WHEN** data exists on the machine outside every declared path
- **THEN** no copy contains it, and the declaration is where a reader learns
  that

#### Scenario: A path inside the protected set is excluded

- **WHEN** a path under a declared path matches a declared exclusion
- **THEN** no copy contains it, and the exclusion is where a reader learns that

### Requirement: A copy is made when the operator asks for it

Each target SHALL receive a copy when the operator runs one command for it, and
copies SHALL NOT start on their own. The limitation is accepted because no
current target is reachable at a regular time: the host reached over SSH is on
the same network only some of the time, so a schedule would fail on most days
and teach the operator to ignore its failures.

#### Scenario: The operator runs a copy

- **WHEN** the operator runs the copy command for a target that is reachable
- **THEN** that target receives a copy of the protected set

#### Scenario: No copy is asked for

- **WHEN** the operator runs no copy command
- **THEN** no copy is made, and the target's growing age is what shows it

#### Scenario: The target's repository does not exist

- **WHEN** a copy runs against a target whose repository was never initialized,
  such as removable media that is not attached
- **THEN** the copy fails rather than creating a repository, because one
  created at an empty mount point would land on the machine's own disk; each
  target is initialized once by hand

### Requirement: Targets and the protected set vary independently

A target SHALL be identified by the location of the copy it holds, and nothing
about the protected set SHALL depend on how many targets exist or what kind
they are. Adding a target SHALL require no edit to the protected set, and
adding a path SHALL require no edit to any target.

#### Scenario: A target is added

- **WHEN** a target is added to the configuration
- **THEN** it receives the same protected set as every existing target, with no
  edit to the declaration of paths

#### Scenario: Targets differ in kind

- **WHEN** targets include a directory on removable media and a host reached
  over SSH
- **THEN** each is configured by its location alone, and none is a special case
  in the declaration

### Requirement: A copy is unreadable without the restore secret

A copy SHALL be encrypted before it leaves this machine, so that whoever holds
the storage — a storage provider, a stolen drive, a host on the network — holds
ciphertext and not file names. This repository SHALL name where the restore
secret is read from and SHALL NOT contain its value.

#### Scenario: Someone else holds the storage

- **WHEN** a target's storage is read by someone without the restore secret
- **THEN** neither the contents of the protected set nor the names of its files
  are recoverable

#### Scenario: This repository is published

- **WHEN** this repository is read by anyone
- **THEN** it gives the path the restore secret is read from, and not the secret

### Requirement: The restore secret does not come out of the backup

The secret needed to read a copy SHALL be reachable without any machine or
stored file of the operator's, and SHALL NOT be recoverable only from the
protected set it unlocks. Credentials kept inside the protected set MAY unlock
anything else, provided the secret that opens the copy is not among them.

#### Scenario: Every device is unavailable

- **WHEN** the machine, its disks and every other device the operator owns are
  unavailable
- **THEN** the restore secret is still obtainable, and a restore can begin

#### Scenario: A circular chain is proposed

- **WHEN** the restore secret would be stored only inside the protected set
- **THEN** the configuration does not satisfy this requirement, because reading
  it would require the copy it opens

### Requirement: A restore needs nothing from this configuration

A restore SHALL require no module, no evaluated configuration and no host of
this configuration. The location of the copy, the restore secret and the
mechanism's own program SHALL be sufficient, together with, for a copy on a
host, the operator's own way into that host, so that a restore works from
unfamiliar hardware and from external media.

#### Scenario: Restoring on a foreign system

- **WHEN** a restore is performed on a system that has never evaluated this
  configuration
- **THEN** the protected set is recovered using only the copy's location, the
  restore secret and the mechanism's program, and for a copy on a host, the
  operator's own way into that host

#### Scenario: The machine that held the copy key is gone

- **WHEN** a copy on a host is restored after the machine whose key wrote it is
  lost
- **THEN** it is reached over SSH with a new key that the host's
  administrator authorizes for the copy account, and the route needs nothing
  from the lost key

### Requirement: Verification compares against independently authored expectations

Verification SHALL compare a restored copy against expectations authored
independently of the declaration being verified, so that a declaration
protecting the wrong set fails rather than agrees with itself. Expectations
derived from the configuration under test SHALL NOT count as verification.

#### Scenario: The declaration protects the wrong set

- **WHEN** the protected set is declared empty, or omits a path it should name
- **THEN** an empty declaration is refused before any unit runs, and an omitted
  path fails verification, rather than either passing against its own
  emptiness

#### Scenario: Expectations are read from the thing under test

- **WHEN** verification takes its expected names and contents from the same
  declaration that produced the copy
- **THEN** it does not satisfy this requirement, whatever its result

### Requirement: Each target's freshness is visible

The age since the last successful copy to each target SHALL be visible to the
operator without the operator asking for it, and a target never attempted SHALL be
distinguishable from one whose last attempt failed. A run that cannot reach its
target SHALL fail visibly to the operator who ran it.

#### Scenario: A target goes stale

- **WHEN** a target has received no copy for a period the operator chooses
- **THEN** its age is shown to the operator in the ordinary course of using the
  machine, without a command being run

#### Scenario: One target is unreachable

- **WHEN** a target cannot be reached when the operator runs copies
- **THEN** that run fails visibly, and every other target still receives its
  copy

#### Scenario: A copy is removed by other means

- **WHEN** a target's copies are deleted outside a copy run
- **THEN** its age still reads from the last successful run, until the next
  restore drill shows otherwise; this is accepted because the age is read from
  a record each run leaves, and reading the copy itself would need the restore
  secret and access to the target, neither of which the display has

### Requirement: A build does not prove a backup

A configuration that evaluates and builds SHALL NOT be read as protecting data,
and a declared target SHALL NOT be read as holding a readable copy until a
restore from it has been observed. The limitation is accepted because no
hermetic test reaches the real storage, network or data: a test proves the
procedure, and only a restore proves the copy. Its cost is that protection is
believed on the strength of the last restore performed.

#### Scenario: Everything builds and every unit succeeds

- **WHEN** the system evaluates, builds, and reports every copy as successful
- **THEN** no claim is made that the protected set is recoverable from any
  target

#### Scenario: A restore has been demonstrated

- **WHEN** a restore from a target has been performed and its result compared
  against independently authored expectations
- **THEN** that target counts as protecting the set, until the declaration or
  the target changes

### Requirement: A host target accepts file transfer only

The credential a copy uses to reach a host target SHALL permit file transfer,
confined by the host to the area holding the copies, and nothing else. It can
still overwrite or delete those copies, or fill the host's disk; this is
accepted because using it needs root on this machine first, and an append-only
target is deferred together with the copy away from the machine.

#### Scenario: The copy credential asks for a shell

- **WHEN** the copy's credential is used to open a shell or run a command on the
  host
- **THEN** the host refuses, and only file transfer is available

#### Scenario: The copy credential reaches beyond the copies

- **WHEN** the copy's credential is used to read or write anything on the host
  outside the area holding the copies, including the host's own login settings
- **THEN** none of it is visible, so the credential cannot be widened from this
  machine
