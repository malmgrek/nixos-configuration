# The disk layout, shared by the rehearsal and the real install. Space past the
# LUKS partition is left without a partition for Ubuntu's own installer.
{ config, lib, ... }:

{
  imports = [ ((import ./pins.nix).disko + "/module.nix") ];

  options.diskLayout.device = lib.mkOption {
    type = lib.types.str;
    description = "Whole-disk device the layout is applied to.";
  };

  config = {
    disko.devices.disk.main = {
      type = "disk";
      inherit (config.diskLayout) device;
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          luks = {
            size = "600G";
            content = {
              type = "luks";
              name = "cryptroot";
              # No passwordFile: disko asks for the passphrase when it formats.
              settings.allowDiscards = true;
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };

    swapDevices = [
      {
        device = "/swapfile";
        size = 16 * 1024;
      }
    ];

    # The swap file gets no resume offset, so a hibernation image would be
    # discarded by the next boot: refuse to write one.
    systemd.sleep.settings.Sleep = {
      AllowHibernation = false;
      AllowHybridSleep = false;
      AllowSuspendThenHibernate = false;
    };
  };
}
