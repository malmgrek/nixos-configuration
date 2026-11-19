{ config, pkgs, ... }:

let

  userName = config.customParams.userName;

in

{

  users.users.${userName}.packages = with pkgs; [
    unstable.claude-code
    unstable.github-copilot-cli
    unstable.opencode
    unstable.openspec
    unstable.pi-coding-agent
    unstable.playwright-mcp
    unstable.playwright-test
    unstable.rtk
  ];

  # The MCP server defaults to Playwright's `chrome` channel, which is probed at
  # /opt/google/chrome/chrome rather than on $PATH and so never resolves on
  # NixOS; naming an executable skips that lookup. Headless because a jailed
  # agent has no X server. Not PLAYWRIGHT_BROWSERS_PATH: the `playwright` CLI
  # wrapper supplies its own matching default, which exporting would override.
  #
  # The wrapper unsets LD_LIBRARY_PATH: the claude-code package prefixes it
  # with its own alsa-lib, built against a newer glibc than this chromium,
  # which then fails to start. The variable reaches every process it spawns.
  environment.sessionVariables = {
    PLAYWRIGHT_MCP_EXECUTABLE_PATH = "${pkgs.writeShellScript "chromium-mcp" ''
      unset LD_LIBRARY_PATH
      exec ${pkgs.chromium}/bin/chromium "$@"
    ''}";
    PLAYWRIGHT_MCP_HEADLESS = "true";
  };

}
