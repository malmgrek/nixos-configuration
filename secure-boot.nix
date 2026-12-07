# Secure Boot: lanzaboote signs the boot files with the operator's own keys,
# created by `sbctl create-keys` before the first install.
{ lib, pkgs, ... }:

let
  lanzaboote = (import ./pins.nix).lanzaboote;
in
{
  # The module file rather than upstream's nixosModules, which would need pkgs
  # while imports are still being resolved.
  imports = [ (lanzaboote + "/nix/modules/lanzaboote.nix") ];

  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.lanzaboote = {
    enable = true;
    package = (import lanzaboote { inherit pkgs; }).packages.lzbt;
    pkiBundle = "/var/lib/sbctl";
  };

  environment.systemPackages = [ pkgs.sbctl ];
}
