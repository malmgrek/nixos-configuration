# Design

## Decisions

| # | Decision | Why |
| - | -------- | --- |
| 1 | Three session variables: `HEROSTRATOS_BASE_URL`, `HEROSTRATOS_MODEL`, `HEROSTRATOS_API_KEY_FILE` | One declaration for both editors. Session variables are read before any shell, so editors started from the desktop see them too. |
| 2 | The base URL keeps the OpenAI form, ending in `/v1` | Every client takes that form, or splits it in one line. A variable cut to suit one client would need re-joining in the others. |
| 3 | The key is read from its file on each request, never exported | A key in the environment is visible to every process the session starts. Reading per request also means replacing the key file needs no restart. |
| 4 | Completion uses minuet in both editors, on the chat endpoint | The two minuet ports share one configuration model. The server offers chat and no fill-in-the-middle endpoint, and minuet supports chat-based completion. |
| 5 | Completion is off by default, with one session-wide toggle | Neither minuet port has a session-wide switch, so each editor adds a few lines: a globalized mode in Emacs, limited to programming and text modes, and a buffer-enter hook in Neovim. In Neovim the plugin is not loaded until the toggle, so an idle session runs none of its code. |
| 6 | gptel has one backend and `gptel-use-tools nil` | gptel defaults tools on. Without a tools setting, a tool added later by any package would reach the model. |
| 7 | CodeCompanion replaces CopilotChat; its tools stay opt-in, and the two network tools always ask | No tool reaches the model unless the operator adds it to a chat. `fetch_webpage` and `web_search` are the tools that reach other hosts, and they ship with no approval setting of their own, so both are set to require approval explicitly. Removing tools would mean naming each one, which breaks as the plugin adds tools. |
| 7a | CodeCompanion's rules autoload is off | Rules would attach `AGENTS.md`, `CLAUDE.md` and a file under the home directory to every chat and inline prompt, content the operator never included; `/rules` still adds them on request. |
| 8 | Completion sends `reasoning_effort: "none"` and `chat_template_kwargs: {enable_thinking: false}`; chat sends neither | A suggestion has a small token budget, which reasoning would spend before any code appears. Engines honour different switches: MTPLX ignores the first and obeys only the second. Chat keeps reasoning, because answer quality matters more there than latency. |
| 9 | `ExitOnForwardFailure yes` for every ssh client on this machine | Another local program may hold the forward's port. Without this, ssh only warns when the forward cannot bind and keeps running, and requests silently reach whatever holds the port. With it, the forward exits, so the port is either the forward or a visible failure. Set system-wide, the forward command needs no change. |
| 10 | All GitHub Copilot editor code goes, including the temporary guards | Nothing left can send to Copilot, so the guards protect nothing and become dead code waiting to break on update. |

## Context

See `proposal.md` -- Why. The constraints that shape the approach:

- The server is the operator's own, on another machine, reached through an SSH
  forward to `127.0.0.1:18000`. It is OpenAI-compatible, serves
  `/v1/chat/completions` and `/v1/responses` with no fill-in-the-middle
  endpoint, and a proxy in front of it checks an API key.
- The model reasons before answering unless the request sends the switch its
  engine obeys: `reasoning_effort: "none"`, or on MTPLX only
  `chat_template_kwargs: {enable_thinking: false}`.
- The server lists models it does not hold, so a client must name its model
  rather than discover one.
- `config/doom` and `config/nvim` are live directories under `dotfiles`. Their
  edits take effect on the editor's next start, without a rebuild.
- Session variables are already declared in `home/default.nix` through
  `environment.sessionVariables`. pam_env reads them at login, so a change needs
  a new login, not only a rebuild.

## Goals / Non-Goals

**Goals:**

- No editor configuration names a host, a model or a key.
- An idle editor makes no requests at all, whether or not the server is up.

**Non-Goals:**

- Checking whether the server is reachable before loading anything. With no
  forward running, a request to the loopback port fails at once (Decision 9
  keeps a half-started forward from hiding that), and requests happen only
  after the operator turns a feature on. A check would cost more than the
  failure it avoids.
- Per-buffer opt-in. Nothing reaches a third party, so session scope is a
  convenience choice, not a security one.
- Managing the SSH forward. It is started by hand, as the server's own
  documentation describes; without it, requests are refused at once.

## Where it reaches the built system

- `home/default.nix` declares the three variables in
  `environment.sessionVariables`. Grep `HEROSTRATOS_` to find them and every
  consumer. If that block were removed, the editors would still start, and every
  AI request would fail visibly for lack of an address. Nothing would fall back
  to another host: both Emacs packages ship cloud defaults (gptel's ChatGPT
  backend, minuet's provider endpoint), and the configuration clears them
  before reading the variables, so a failed read leaves nothing to send to.
- `copilot-language-server` leaves the package list in `home/default.nix`. After
  a rebuild, `command -v copilot-language-server` finds nothing.
- `programs.ssh.extraConfig` in the same file puts `ExitOnForwardFailure yes`
  into the system ssh client config. `ssh -G localhost` shows it in effect. A
  user `~/.ssh/config` that sets it to `no` would win, because ssh takes the
  first value it reads; no such file is managed here.
- The editor decisions live in `config/doom/config.el`, `config/doom/packages.el`
  and `config/nvim/lua/plugins/`. Without them, a reader would find gptel or
  minuet pointed at a hard-coded address or at a cloud default.

## Risks / Trade-offs

- [A GUI editor started before the next login lacks the variables] -> The tasks
  check the variables inside a desktop-launched editor, after logging out and
  back in.
- [Something else listens on port 18000 when the forward starts] -> The forward
  exits (Decision 9). If the other listener starts first and no forward is
  running, requests still reach it. That is accepted: it needs the operator to
  turn editor AI on while forgetting the forward. What is exposed is the key
  and the buffer contents of that request, to a local process the operator or
  one of their agent sessions started -- nothing leaves the machine.
- [A local model completes worse and slower than Copilot] -> Accepted. It is the
  price of the boundary in the spec.
- [The server forwards requests elsewhere] -> Outside the editors' sight; the
  spec states where the boundary stops.

## Migration Plan

1. The operator creates the key file, readable only by them, at the path
   `HEROSTRATOS_API_KEY_FILE` names.
2. Rebuild, log out and back in, run `doom sync`, and let lazy.nvim install the
   new plugins and clean the removed ones.
3. Rollback: revert the branch, rebuild, and run `doom sync`. The key file
   stays and harms nothing.

## Open Questions

None. Both were answered during implementation (Decisions 5 and 7).
