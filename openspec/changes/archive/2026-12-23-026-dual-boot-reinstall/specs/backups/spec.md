# Spec Delta

## MODIFIED Requirements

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

## ADDED Requirements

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
