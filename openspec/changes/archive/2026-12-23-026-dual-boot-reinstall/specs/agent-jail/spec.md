## MODIFIED Requirements

### Requirement: Persistent per-agent state

Each jailed harness SHALL have its own state directory, bound over the home
directory path so that the agent's own configuration and history persist across
sessions while the operator's real home remains absent. The state directory
SHALL be selectable independently of the command name, so a variant can isolate
one project's agent history from every other project's.

#### Scenario: State survives a session ending
- **WHEN** a jailed session writes to its home directory and exits, and a new
  session is started later
- **THEN** the earlier content MUST still be present

#### Scenario: The operator's home is still absent
- **WHEN** a jailed session lists its home directory
- **THEN** it MUST contain only agent state, the read-only tool-profile paths
  that keep `PATH` working, the empty mount points the session mechanism
  creates, and the directories revealed at launch together with the parents
  leading to them -- and no other directory of the operator's real home

#### Scenario: A user with no Nix profile still launches
- **WHEN** `~/.nix-profile` or `~/.local/state/nix/profile` is absent or
  dangling on the host, as after a restore onto a fresh system
- **THEN** every jailed command MUST still launch, without that path bound
