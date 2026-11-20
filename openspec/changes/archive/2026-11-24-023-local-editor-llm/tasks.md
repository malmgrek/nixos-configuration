# Tasks

## 1. Shared declaration

- [x] 1.1 In `home/default.nix`, add `HEROSTRATOS_BASE_URL`
  (`http://127.0.0.1:18000/v1`), `HEROSTRATOS_MODEL` (`qwen3.6-35b-a3b`) and
  `HEROSTRATOS_API_KEY_FILE` (`$HOME/.config/herostratos/api-key`) to
  `environment.sessionVariables`, set `programs.ssh.extraConfig` to
  `ExitOnForwardFailure yes`, and remove `unstable.copilot-language-server`
  from the package list.
  Validation: `nix-instantiate '<nixpkgs/nixos>' -A system -I nixos-config=./hosts/spyridon`

- [x] 1.2 In a subsection of the README's "AI development tools" section, document that
  editor AI uses only the operator's server through the SSH forward, which
  variables declare it, and that
  the operator creates the key file by hand with mode 0600. Seeing the
  variables in a desktop-launched editor needs a rebuild and a new login, so
  that check is run by the operator and recorded here: `M-: (getenv
  "HEROSTRATOS_BASE_URL")` in Emacs, and `:echo $HEROSTRATOS_BASE_URL` in Neovim.
  Validation: `grep -n 'HEROSTRATOS_API_KEY_FILE' README.md`

## 2. Doom Emacs

- [x] 2.1 Remove copilot.el: its `package!` entry, its `use-package!` block, the
  secret-file regexp, both advices and the `SPC t C` binding.
  Validation: `grep -n 'copilot' config/doom/config.el config/doom/packages.el` prints only gptel lines that task 2.2 removes, or nothing.

- [x] 2.2 Rework gptel: one OpenAI-compatible backend built from
  `HEROSTRATOS_BASE_URL` and `HEROSTRATOS_MODEL`, with its key read from
  `HEROSTRATOS_API_KEY_FILE` on each request. Remove the Copilot and Ollama
  backends and `my/read-openai-api-key`, and keep `gptel-use-tools nil`. The
  operator then checks that a chat message reaches the server, and that with
  the key file moved away a message fails visibly and Emacs stays usable.
  Validation: `grep -nE 'gh-copilot|make-ollama|openai-api-key|127\.0\.0\.1' config/doom/config.el` prints nothing.

- [x] 2.3 Add `minuet.el` on the server's chat endpoint, sharing the backend
  values from task 2.2 and sending both reasoning switches (design decision 8). Leave it off at startup, and bind one leader
  key that turns automatic suggestions on or off for the session. Use the
  plugin's own global mode if the installed version has one; otherwise turn
  its per-buffer mode on through a hook while the toggle is set. The operator
  then checks three things: typing before the toggle makes no request;
  suggestions appear in newly opened buffers after it; and with the server
  stopped, typing with the toggle on does not hang Emacs.
  Validation: `emacs --batch --eval '(with-temp-buffer (insert-file-contents "config/doom/config.el") (condition-case nil (while t (read (current-buffer))) (end-of-file (message "parses"))))'`

## 3. Neovim

- [x] 3.1 Remove `config/nvim/lua/plugins/copilot.lua` and the
  `ai.copilot-chat` import in `config/nvim/lua/config/lazy.lua`, along with its
  comment line about the dropped `ai.copilot` extra.
  Validation: `grep -rn -i 'copilot' config/nvim/lua` prints only the commented supermaven line.

- [x] 3.2 Add `minuet-ai.nvim` on the chat endpoint, built from the three
  variables and sending both reasoning switches (design decision 8). Read the key file on each request. Do not load the plugin until a
  `<leader>a` toggle turns automatic suggestions on for the session. The
  operator then checks three things: before the toggle, `:Lazy` lists minuet as
  not loaded; after it, suggestions appear in newly opened buffers; and with
  the key file moved away, typing with the toggle on reports the missing key
  without breaking Neovim.
  Validation: `nvim --headless -u NONE -c 'lua assert(loadfile("config/nvim/lua/plugins/minuet.lua"))' -c q`

- [x] 3.3 Add CodeCompanion with one OpenAI-compatible adapter built from the
  three variables, set as every interaction's adapter, with the shipped
  adapters hidden, the `fetch_webpage` and `web_search` tools set to
  require approval, and rules autoload turned off.
  The operator then checks that a chat message reaches the server, that the
  adapter list shows only this adapter, and that with the key file moved away
  a message fails visibly and Neovim stays usable. Then, with
  `@{fetch_webpage}` added to a chat, asking for a page shows an approval
  prompt before anything is fetched.
  Validation: `nvim --headless -u NONE -c 'lua assert(loadfile("config/nvim/lua/plugins/codecompanion.lua"))' -c q`

- [x] 3.4 Let lazy.nvim drop the removed plugins from
  `config/nvim/lazy-lock.json`: run `:Lazy clean` and `:Lazy sync` in Neovim,
  then confirm the key appears nowhere in the repository or the running
  system's closure. The checks read the key file as patterns and print only a
  verdict or a count, never the key.
  Validation: `grep -rqF -f "$HEROSTRATOS_API_KEY_FILE" --exclude-dir=.git . && echo FOUND || echo absent` prints `absent`,
  `nix-store -qR /run/current-system | xargs grep -rlsF -f "$HEROSTRATOS_API_KEY_FILE" | wc -l` prints `0`, and `grep -c -i copilot config/nvim/lazy-lock.json` prints `0`.

## Unreconciled
