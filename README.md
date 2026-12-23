# Definition of my NixOS system

This is my personal NixOS configuration. As of now, I have only installed NixOS
on my present laptop, Lenovo P14s, alongside Windows. At some point, I will
probably also install NixOS on my home server and add the configurations here. A
nice thing about NixOS is that it greatly facilitates managing multiple machines
in a reproducible way.

The most important sources of inspiration have been

- jluttine's [Nixos configuration](https://github.com/jluttine/nixos-configuration "Link to GitHub repo")
- hlissner's [Dotfiles](https://github.com/hlissner/dotfiles "Link to GitHub repo")

## Summary

I installed NixOS through USB. The installer doesn't do any disk partitioning or formatting, so one needs to do that by oneself, e.g. according to the official manual instructions.

The repository is a flake with one `nixosConfigurations` entry per host, each
listed in `flake.nix` and named after its directory under `./hosts/`. The
hostname picks which one is built:

```shell
nixos-rebuild switch --flake ~/NixOS --sudo
```

Every input, nixpkgs included, is pinned in `flake.lock`, so an update is a
commit that can be reverted. Run these from `~/NixOS`:

| Task | Command |
| ---- | ------- |
| Update every input | `nix flake update`, rebuild, `git commit flake.lock` |
| Update one input | `nix flake update nixpkgs-unstable` |
| Preview before switching | `nixos-rebuild build --flake .` then `nix store diff-closures /run/current-system ./result` |
| Try without making it the boot default | `nixos-rebuild test --flake . --sudo` (a reboot undoes it) |
| Upgrade the NixOS release | change `nixos-26.11` in `flake.nix`, then `nix flake update nixpkgs` and rebuild; leave `system.stateVersion` alone |
| Roll back | pick an older generation at boot, or restore the previous `flake.lock` from git and rebuild |
| Free disk space | `sudo nix-collect-garbage --delete-older-than 14d` (`-d` keeps no older generation to boot) |

disko and lanzaboote follow release tags in `flake.nix`, so updating them is an
edit of the tag. A new file is invisible to the flake until `git add`.

Where the repository itself sits is no longer free, though. Some dotfiles are
read from the working tree at runtime instead of being copied into the Nix
store, and the links that do that name an absolute path: `/home/<user>/NixOS`,
unless `customParams.repoPath` says otherwise. Check the repository out there or
set that option to match, or the applications concerned lose their
configuration, falling back to their own defaults.

## Description

I have tried to compose the configurations so that it is

- _modular_,
- _reasonably
  simple_, and that
- _I can configure my work laptop with it_.

While "developing" the configuration, at the same time I took a shot at
including all my dotfiles in it. This used to go through [Home
Manager](https://github.com/nix-community/home-manager "Link to Home Manager
GitHub project"), a system for managing a Linux user environment, but no longer:
the per-user modules under `./home/` are plain NixOS modules now, and most of
the dotfiles they used to generate are live files in `./config/`. Cloning this
repository therefore needs no home-manager channel.

### Dotfiles

Six directories under `./config/` reach `~/.config` as symlinks into this
repository, declared in `home/dotfiles.nix`: `doom`, `nixpkgs`, `nvim`,
`opencode`, `tmux` and `zsh`. Editing a file in one of them takes effect when
its application next reads it, with no rebuild in between.

For zsh and tmux the live file is the second of two layers: `/etc/zshrc` and
`/etc/tmux.conf` carry what cannot be live -- the plugin paths, which exist
only once the system is built -- and each tool reads them before the file in
this repository.

Everything else under `./config/` still needs a rebuild. `config/i3`,
`config/rofi`, `config/i3status-rs` and `config/dunst` are copied into the store
and delivered through `/etc` rather than the home directory, dunst's with its
notification geometry substituted in as a pixel constant. Alacritty's is the
one configuration still generated outright: it embeds the colour mode, and its
search path offers no system layer to carry that, so the home directory links
at the built file rather than at the working tree.

What the live arrangement costs is worth knowing. A successful `nixos-rebuild
build` no longer proves the desktop is configured correctly, and a rollback does
not revert a dotfile: the working tree is the only copy, so git holds the
history instead of the store. An application writing its own settings writes
them here, which is intended -- the choice shows up as a change to commit or
discard rather than being overwritten on the next rebuild. And a link replaces
whatever occupies its path, recursively, every time the configuration is
activated, `nixos-rebuild test` included. Dropping a directory from
`home/dotfiles.nix` does not undo that: tmpfiles creates links and never
retracts them, so the leftover has to be deleted by hand.

### AI development tools

`home/ai.nix` installs the Claude Code, Copilot CLI, opencode, OpenSpec and
pi executables, together with the Playwright tooling and `rtk`.

`home/agent-jail.nix` adds `jailed-*` variants that confine a session to the
directory it was launched from. Leading flags show it further directories at
their real paths: `--reveal <dir>` read-only, `--reveal-rw <dir>` writable, as
in `jailed-claude --reveal ~/Code/my/lib`. A revealed path, after resolving
symlinks, must be a directory under the home directory, not the home directory
itself, with no hidden component, and outside the project; anything else aborts
the launch. The jail only makes the directory present -- add it to the agent
yourself, e.g. with Claude Code's `/add-dir`.

#### Editor AI

Completion and chat in Doom Emacs and Neovim talk to one server only: the
operator's own model server, reached through an SSH forward that is started by
hand. Without the forward, requests fail at once, unless some other local
program happens to be listening on the same port. Every ssh client here has
`ExitOnForwardFailure yes`, so a forward whose port is already taken exits
instead of quietly leaving requests to whatever holds it.
`home/default.nix` declares the server in three session variables:

- `HEROSTRATOS_BASE_URL`: the local end of the forward.
- `HEROSTRATOS_MODEL`: the model every request names.
- `HEROSTRATOS_API_KEY_FILE`: where the API key is read from.

The key itself is in neither this repository nor the Nix store. Create its file
readable only by you; the test keeps a second run from emptying an existing key:

```sh
[ -e ~/.config/herostratos/api-key ] || install -Dm600 /dev/null ~/.config/herostratos/api-key
$EDITOR ~/.config/herostratos/api-key
```

Session variables are read at login, so a change to them needs a rebuild and a
new login. To check what a desktop-launched editor sees, run
`M-: (getenv "HEROSTRATOS_BASE_URL")` in Emacs or `:echo $HEROSTRATOS_BASE_URL` in
Neovim.

#### Nix in coding projects

A jailed agent can read the whole Nix store, and so can every local user. Project
source that reaches the store is therefore readable from every other project's
session, even though the jail hides the home directory. This is accepted because
Nix makes the store readable to every local user by design, and the jail does
not change that. Two habits keep project source out of it:

- **Nix supplies tools only.** Keep a project's Nix files in `nix/` and enter
  them as a path flake: `use flake path:./nix` in `.envrc`, or
  `nix develop path:./nix`. That copies only `nix/` to the store, while a flake
  at the project root, or `?dir=nix`, copies every tracked file. nixpkgs comes
  from the project's own `nix/flake.lock`, not `<nixpkgs>`, which follows the
  system and moves with it. A classic `shell.nix` is fine too, if it never
  refers to project files.
- **Project paths are strings set by the shell.** A path literal such as
  `./src` put into a Nix string is copied to the store. Set `PYTHONPATH` and
  the like in `.envrc` (`path_add PYTHONPATH src`) or in a `shellHook` with
  `$(git rev-parse --show-toplevel)`.

### Desktop environment

Currently I use an i3 based desktop environment that is included in the configuration as a module.

<!-- TODO: add a new screenshot as resources/screenshot.png and restore the
     image link below. The network block hides the network name until clicked,
     so capture it in that resting state -- and check the rest of the bar, the
     tray and any notification on screen before committing an image. -->

_Screenshot to be added._

## Installation alongside Windows

This [Stian Lågstad's
blogpost](https://stianlagstad.no/2020/09/dual-booting-nixos-and-windows-10-a-step-by-step-guide/ "Link to blog") was a useful reference when configuring an encrypted partition
for NixOS on a machine with an existing Windows installation.

TODO: Write an own version for reference.

## Roadmap

See [ROADMAP.md](ROADMAP.md).
