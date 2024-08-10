{
  description = "Build image";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-22.11";
  outputs =
    { self, nixpkgs }:
    rec {
      nixosConfigurations.rpi4 = nixpkgs.lib.nixosSystem {
        modules = [
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-raspberrypi.nix"
          {
            nixpkgs.config.allowUnsupportedSystem = true;
            nixpkgs.hostPlatform.system = "aarch64-linux";
            nixpkgs.buildPlatform.system = "x86_64-linux"; # If you build on x86 other wise changes this.
            # This configuration worked on 09-03-2021 nixos-unstable @ commit 102eb68ceec
            # The image used https://hydra.nixos.org/build/134720986
          }
          ./configuration.nix
        ];
      };
      images.rpi4 = nixosConfigurations.rpi4.config.system.build.sdImage;
    };
}
