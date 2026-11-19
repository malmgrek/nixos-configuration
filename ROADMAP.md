# Roadmap

- [ ] VirtualBox
- [ ] Color switching without a rebuild: the mode is still a NixOS option, so
      flipping it costs a rebuild and a re-login even though the dotfiles that
      follow it are live
- [ ] Move alacritty to a live dotfile, once colour switching no longer needs
      interpolating -- that and the lack of a system layer are the two reasons
      it is still generated
- [ ] Installation instructions
- [ ] CUDA
- [ ] Playwright run from an agent's Bash tool (not the MCP server) still
      inherits the claude-code package's `LD_LIBRARY_PATH` and crashes chromium;
      see the comment in `home/ai.nix`

### Find out a way to manage a global roadmap in my development projects
- There are many of them. How to manage a top-level backlog that sees all
  projects and that I can efficiently use. 
- Use Emacs / Nvim or some desktop or web app? Should also be visible for AI
  agent (client) if requested.
- Often projects development items have priority dependencies that are currently
  only in my head. It is not efficient to list dependencies in each project's
  openspec or ROADMAP.md or such
