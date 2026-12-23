inputs: [
  (self: super: with super; {

    #
    # Occasionally, "stable" packages are broken or incomplete, so access to the
    # bleeding edge is necessary, as a last resort. If needed, comment out
    # and use in configuration instead of `pkgs`
    #
    # Pure evaluation has no builtins.currentSystem, so the system is passed.
    unstable = import inputs.nixpkgs-unstable {
      inherit config;
      system = super.stdenv.hostPlatform.system;
    };

  })
]
