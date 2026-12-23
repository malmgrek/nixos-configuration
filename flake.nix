{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # Not flakes: imported from source, so their own inputs stay out of this
    # lock.
    disko = { url = "github:nix-community/disko/v1.13.0"; flake = false; };
    lanzaboote = { url = "github:nix-community/lanzaboote/v1.2.0"; flake = false; };
    nix-index-database = { url = "github:nix-community/nix-index-database"; flake = false; };
  };

  outputs = inputs:
    let
      host = name: inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [ ./hosts/${name} ];
      };
    in
    {
      nixosConfigurations = {
        spyridon = host "spyridon";
        rehearsal = host "rehearsal";
      };
    };
}
