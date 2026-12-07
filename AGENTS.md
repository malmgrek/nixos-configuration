## Guidance for AI Assistants

- **Stay inside the project directory.** Read and write nothing above it, and run
  nothing that reaches above it. A task that appears to need an outside path is a
  task to stop and ask about, unless the path is listed under Path exceptions
  below.
- **Never read secrets into context.** `.env`, keyfiles, tokens, credentials: not
  read, not copied, not echoed into a file, a diff, or a commit message. Write a
  placeholder and say which value a human has to fill in.
- **Nothing leaves the machine unasked.** No new network calls, no installs from a
  registry, no posting project content to an external service unless the task
  asked for it.
- **A known gap is a thing to fix, not a baseline.** Never cite an existing
  weakness as grounds for introducing another, and do not design down to the
  level an existing gap has set. That a gap is already public makes it no more
  acceptable. If one blocks the task, say so and stop.
- **Verify the agent jail against bait, not against real secrets.** When you
  check that the jail still confines a session, create a decoy directory
  outside it and assert that one absent inside, so a broken jail exposes bait.
  Keep absence checks existence-only -- never list a directory, which prints
  real filenames at exactly the moment the jail has failed -- and place them
  only on paths no session could itself create. No such check exists in this
  repository yet; this is how to write one when it is needed. What does have a
  check is the premise the jail rests on, not its containment:
  tests/trusted-users.nix grants the Nix daemon's trust by each route that
  assertion reads, and requires it to be the one assertion that fails. It is a
  Nix expression, evaluated by hand; every attribute must be true.
- **Check the running system rather than reasoning about it.** A successful
  `nix-instantiate` proves the configuration evaluates, never that the machine
  behaves: a value read at startup, a symlink's target and an application's own
  write-back are all invisible to it and all one command away. Where a claim is
  about runtime, name that command and ask for its output early rather than
  verifying at the end. A conclusion drawn from module source or from a comment
  in this repository is a guess with a citation -- comments here have outlived
  the behaviour they described, and a check that runs is worth more than a
  second reading of the diff.
- **Read the diff before this repository is pushed.** It is published, and
  pushes are rare enough that a push covers months of work. Read
  `git log -p origin/master..master` against the publication rule in
  `openspec/config.yaml` before pushing. A push updates `origin/master`
  locally, so it stays current without a fetch; if it is missing, the command
  fails rather than showing an empty diff. Before that read, run
  `tests/publishable.sh` over the whole tracked tree and judge each location it
  prints. It never prints matched text; keep it that way. Text that refers to
  something already public must not say where it is: name a defect in pushed
  history, never its file or what it shows.
- **Keep inline comments short.** One or two sentences, and only content the
  code cannot show: why a decision went the way it did, or a detail whose
  absence would mislead the next reader. Never restate what the line below
  does. Reasoning that needs a paragraph belongs in the change's design
  document, not beside the code.
- **Keep exploration compact.** Present findings as at most five bullets, then
  one question. Flag the bullet you are least confident in. Detail on request —
  a wall of text costs more to read than it saves to write.
- **Don't hand-edit generated workflow files.** The `openspec-*` skills and
  `.claude/commands/opsx/*` come from the `openspec` CLI; run `openspec update`
  rather than editing them, or the next update silently reverts you. Project
  tuning belongs in `openspec/config.yaml` and the agents under `.claude/agents/`.

### Path exceptions

Paths outside the project the agent may use, and how far. Empty means no
exceptions: the project directory is the whole world.

| Path | Access | Why |
| ---- | ------ | --- |
| `~/Code/my/herostratos` | read+write | The other machine's nix-darwin configuration, which holds the backup target's account and SSH settings. |

`Access` is `read` or `read+write`. A path absent from this table is forbidden
even if a similar one is present.

<!-- Deliberately no pointer back to the agent-workflow repository. A project's
     AGENTS.md is written for a stranger reading the project; a path to a private
     repo on one machine is unfollowable by them and unactionable by an agent.
     The upstream-first habit is the maintainer's, and it is stated in this
     repository's own README instead. -->
