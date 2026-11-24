{ config, lib, pkgs, ... }:

with lib;
let
  cfg = config.backups;
in {

  options.backups = {
    paths = mkOption {
      type = types.listOf types.str;
      description = "The protected set: every path copied, to every target.";
    };
    exclude = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Patterns under `paths` that are not copied.";
    };
    targets = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "Target name to restic repository URL.";
    };
    passwordFile = mkOption {
      type = types.str;
      default = "/etc/restic/password";
      description = ''
        Root-only file the repository passphrase is read from. Placed by hand,
        never in this repository; while absent, every unit fails.
      '';
    };
    cacheDir = mkOption {
      type = types.str;
      default = "/var/cache/restic";
      description = "restic's local cache; one subdirectory per repository.";
    };
    keep = mkOption {
      type = types.attrsOf types.int;
      default = { daily = 7; weekly = 4; monthly = 12; };
      description = "Snapshots kept per `restic forget --keep-<name>`.";
    };
  };

  config = {

    # Upstream skips the backup step for an empty list and reports success.
    assertions = [{
      assertion = cfg.targets == { } || cfg.paths != [ ];
      message = "backups: targets are declared but the protected set is empty.";
    }];

    services.restic.backups = mapAttrs (_: repository: {
      inherit repository;
      inherit (cfg) paths exclude passwordFile;
      # Never create a repository: an unmounted media path would otherwise
      # receive one on the root filesystem.
      initialize = false;
      # Started by the operator: removable targets are attached at no set time.
      timerConfig = null;
      pruneOpts = mapAttrsToList (k: v: "--keep-${k} ${toString v}") cfg.keep;
    }) cfg.targets;

    systemd.services = mapAttrs' (name: _:
      nameValuePair "restic-backups-${name}" {
        environment.RESTIC_CACHE_DIR = mkForce cfg.cacheDir;
        # Outcome stamps for backup-age; the repository is root-only and
        # usually unplugged, and a failed run leaves nothing in it.
        serviceConfig.StateDirectory = "backups";
        serviceConfig.ExecStopPost = [
          (pkgs.writeShellScript "backup-outcome-${name}" ''
            if [ "$SERVICE_RESULT" = success ]; then f=ok; else f=failed; fi
            touch "$STATE_DIRECTORY/${name}.$f"
          '')
        ];
      }) cfg.targets;

    environment.systemPackages = [
      (pkgs.writeShellScriptBin "backup-age" ''
        exec ${pkgs.runtimeShell} ${./backup-age.sh} "$@" ${escapeShellArgs (attrNames cfg.targets)}
      '')
    ];

  };

}
