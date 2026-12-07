# The virtual machine the reinstall is rehearsed on: the modules the install
# depends on, one user, nothing of the desktop.
{ config, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
    ../../options.nix
    ../../disk-layout.nix
    ../../secure-boot.nix
    ../../backups.nix
    ../../backup-set.nix
  ];

  system.stateVersion = "26.11";

  diskLayout.device = "/dev/vda";
  # ext4's lazy inode-table zeroing would land as ciphertext and grow the
  # sparse image by about 10 GB; a mount option, so the layout is unchanged.
  disko.devices.disk.main.content.partitions.luks.content.content.mountOptions =
    [ "defaults" "noinit_itable" ];

  networking.hostName = "rehearsal";
  # The VM's user network carries no mDNS; install/rehearse.sh forwards this
  # address to the Mac.
  networking.hosts."10.0.2.100" = [ "herostratos.local" ];
  # Reached only through install/rehearse.sh's loopback forward, so commands
  # can be pasted from the host.
  services.openssh.enable = true;

  # Password set with `nixos-enter` after install, as on the real machine.
  users.users.${config.customParams.userName} = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };
}
