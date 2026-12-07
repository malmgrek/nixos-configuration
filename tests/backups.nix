# VM bench for ../backups.nix: drives the real units, asserts against literals.
# Run: nix-build tests/backups.nix --no-out-link
let
  pkgs = import <nixpkgs> { };
  keys = import <nixpkgs/nixos/tests/ssh-keys.nix> pkgs;
  repo = "sftp:backup@server:/repo";
  verify = ../restore/verify.sh;
  # Written here, never derived from the module: a wrong declaration must fail.
  manifest = pkgs.writeText "manifest" ''
    b6a98d9ce9a2d9149288fa3df42d377c3e42737afdcdaf714e33c0a100b51060  /fixture/a
    f2c82decdd7181cf98945929a62598db7e6b477e11f6e0eb0ae97020eff151ad  /fixture/sub/b
  '';
  # 3.5, empty set: refused at evaluation, so checked here rather than in a VM.
  # The module alone, over stub options, so the assertions are only its own.
  emptyRefused = paths:
    let
      inherit (pkgs) lib;
      any = lib.mkOption { type = lib.types.unspecified; default = { }; };
      stub.options = {
        assertions = lib.mkOption { type = lib.types.listOf lib.types.unspecified; };
        services.restic.backups = any;
        systemd.services = any;
        environment.systemPackages = any;
      };
      cfg = (lib.evalModules {
        specialArgs = { inherit pkgs; };
        modules = [ ../backups.nix stub { backups = { inherit paths; targets.t = "/t"; }; } ];
      }).config;
    in !(builtins.all (a: a.assertion) cfg.assertions);
  sshClient = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.restic ];
    programs.ssh.extraConfig = "StrictHostKeyChecking accept-new";
  };
in
assert emptyRefused [ ] && !emptyRefused [ "/fixture" ];
pkgs.testers.runNixOSTest {
  name = "backups";

  nodes = {
    server = {
      services.openssh.enable = true;
      # As the other machine is set up: a dedicated account held to sftp
      # inside a root-owned chroot, so the key reaches only the repository.
      users.users.backup = {
        isNormalUser = true;
        openssh.authorizedKeys.keys = [ keys.snakeOilEd25519PublicKey ];
      };
      services.openssh.extraConfig = ''
        Match User backup
          ForceCommand internal-sftp
          ChrootDirectory /srv/chroot
          AllowTcpForwarding no
      '';
    };

    client = { lib, ... }: {
      imports = [ ../backups.nix sshClient ];
      backups = {
        paths = [ "/fixture" ];
        exclude = [ "/fixture/skip" ];
        targets = {
          remote = "${repo}/main";
          absent = "/mnt/absent/restic";
        };
      };
      specialisation.wrong.configuration.backups = {
        paths = lib.mkForce [ "/fixture/sub" ];
        targets = lib.mkForce { remote = "${repo}/wrong"; };
      };
    };

    # Imports nothing of this repository's configuration.
    foreign = sshClient;
  };

  testScript = ''
    import json

    def snapshots():
        return len(json.loads(client.succeed("restic-remote snapshots --json")))

    def age():
        # Unprivileged, as the status bar reads it.
        return client.succeed("su -s /bin/sh nobody -c /run/current-system/sw/bin/backup-age").strip()

    start_all()
    server.wait_for_unit("sshd.service")
    server.succeed("install -d -m 755 -o root /srv/chroot && install -d -m 700 -o backup /srv/chroot/repo")
    for m in (client, foreign):
        m.wait_for_unit("multi-user.target")
        m.succeed("install -Dm600 ${keys.snakeOilEd25519PrivateKey} /root/.ssh/id_ed25519")

    client.succeed(
        "mkdir -p /etc/restic /fixture/sub",
        "echo test-passphrase > /etc/restic/password",
        "chmod 600 /etc/restic/password",
        "printf 'alpha\\n' > /fixture/a",
        "printf 'beta\\n' > /fixture/sub/b",
        "mkdir -p /fixture/skip && printf 'gamma\\n' > /fixture/skip/c",
        "restic-remote init",
    )

    with subtest("3.2: a target never attempted is not a failed target"):
        assert age() == "backup: absent never, remote never", age()

    with subtest("3.1, 3.2: a copy restores; an absent target fails alone"):
        client.execute("systemctl start restic-backups-absent.service restic-backups-remote.service")
        client.succeed("systemctl is-failed restic-backups-absent.service")
        assert age() == "backup: absent failed, remote 0d", age()
        client.succeed("sh ${verify} ${repo}/main /etc/restic/password ${manifest}")

    with subtest("an excluded path is not in the copy"):
        listing = client.succeed("restic-remote ls latest")
        assert "/fixture/a" in listing and "/fixture/skip" not in listing, listing

    with subtest("the copy key transfers files but runs no command"):
        out = client.execute("timeout 20 ssh -T backup@server 'echo shell-ran' </dev/null 2>&1")[1]
        assert "shell-ran" not in out and "sftp connections only" in out, out

    with subtest("the copy key sees only the chroot"):
        out = client.succeed("echo 'ls /' | sftp -b - backup@server")
        assert "repo" in out and "etc" not in out and "home" not in out, out

    with subtest("3.3: restore on a node without this configuration"):
        foreign.succeed("echo test-passphrase > /tmp/pw")
        foreign.succeed("sh ${verify} ${repo}/main /tmp/pw ${manifest}")

    with subtest("3.4: a missing passphrase fails the unit and adds no copy"):
        before = snapshots()
        client.succeed("mv /etc/restic/password /etc/restic/password.away")
        client.fail("systemctl start restic-backups-remote.service")
        client.succeed("systemctl is-failed restic-backups-remote.service")
        client.succeed("mv /etc/restic/password.away /etc/restic/password")
        assert snapshots() == before

    with subtest("3.5: a wrong protected set fails verification"):
        client.succeed("/run/booted-system/specialisation/wrong/bin/switch-to-configuration test")
        client.succeed("restic-remote init")
        client.succeed("systemctl start restic-backups-remote.service")
        # A snapshot exists, so the failure below is the comparison's.
        assert snapshots() == 1
        client.fail("sh ${verify} ${repo}/wrong /etc/restic/password ${manifest}")
  '';
}
