let
  nixpkgs = builtins.getFlake "nixpkgs";
  inherit (nixpkgs) lib;
  pkgs = import nixpkgs { system = builtins.currentSystem; };

  user = builtins.getEnv "USER";
  hostname = lib.strings.trim (builtins.readFile "/etc/hostname");
  # checks if a flake has packages for current system
  flakeHasPackages =
    flake: flake.outputs ? "packages" && flake.outputs.packages ? "${builtins.currentSystem}";
  flakeHasValidNixosConfigs =
    flake: flake.outputs ? "nixosConfigurations" && flake.outputs.nixosConfigurations ? "${hostname}";
  flakeHasValidHmConfigs =
    flake:
    flake.outputs ? "homeConfigurations" && flake.outputs.homeConfigurations ? "${user}@${hostname}";
in
nixpkgs
// {
  inherit pkgs;
  load =
    flakeRef:
    let
      flake = builtins.getFlake flakeRef;
    in
    flake.outputs
    // lib.attrsets.optionalAttrs (flakeHasPackages flake) {
      p = flake.outputs.packages.${builtins.currentSystem};
    }
    // lib.attrsets.optionalAttrs (flakeHasValidNixosConfigs flake) {
      sys = flake.outputs.nixosConfigurations.nixosConfigurations.${hostname};
    }
    // lib.attrsets.optionalAttrs (flakeHasValidHmConfigs flake) {
      home = flake.outputs.homeConfigurations."${user}@${hostname}";
    }
    // {
      inherit flake;
    };
}
