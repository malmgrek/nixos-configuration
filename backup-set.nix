# What this machine protects and where it goes; shared with the rehearsal host
# so the rehearsed restore uses the real target.
{ config, ... }:

let
  home = "/home/${config.customParams.userName}";
in
{
  # The whole home minus what regenerates; the survey in restore/README.md
  # is where exclusions are settled.
  backups = {
    paths = [ home ];
    exclude = [
      "${home}/.local/share/Trash"
      "${home}/VirtualBox VMs"
      "${home}/.local/share/docker"
      "${home}/.local/share/containers"
      "${home}/.local/share/uv"
      "${home}/.gradle/caches"
      "${home}/.gradle/wrapper"
      "${home}/.cargo/registry"
      # The server's copy of IMAP mail; local folders and the profile stay.
      "${home}/.thunderbird/*/ImapMail"
      # Sites' offline caches; their stored data (IndexedDB) stays.
      "${home}/.config/chromium/*/Service Worker"
      "${home}/.config/chromium/*/GPUCache"
      # Names matched at any depth, so agent homes and projects are covered.
      ".cache"
      ".npm"
      ".copilot"
      "node_modules"
      "__pycache__"
      ".direnv"
      ".venv"
      ".metals"
      ".bloop"
    ];
    # A dedicated account on the other machine, held to sftp inside a chroot.
    targets.mac = "sftp:backup@herostratos.local:/spyridon";
  };

  # Root's copies use one key, which the other machine forces to sftp; the
  # Match keeps the operator's own sessions on their own keys.
  programs.ssh.extraConfig = ''
    Match localuser root host herostratos.local
      IdentityFile /root/.ssh/backup_ed25519
      IdentitiesOnly yes
  '';
}
