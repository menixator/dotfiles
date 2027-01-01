{
  description = "My NixOS config";
  outputs =
    {
      self,
      ...
    }@args:
    let
      pins = (import ./.tack) { overrides = args.tackOverrides or { }; };
      mkInputs = import ./flake/tack-merge.nix;
      # merge tackinputs and inputs
      inputs = mkInputs args pins;
    in
    inputs.flake-parts.lib.mkFlake
      {
        inherit inputs;

        # Workaround for flake-parts erroring without `nixpkgs` as a flake input.
        # https://github.com/hercules-ci/flake-parts/pull/357
        # https://github.com/manic-systems/tack/issues/263
        self = self // {
          inherit inputs;
        };
      }
      (
        {
          self,
          inputs,
          mkSystem,
          mkHome,
          ...
        }:
        {
          imports = [
            inputs.treefmt-nix.flakeModule
            inputs.git-hooks.flakeModule
            inputs.flake-parts.flakeModules.modules
            inputs.home-manager.flakeModules.home-manager
            inputs.flake-parts.flakeModules.easyOverlay
            ./flake/kit.nix
            ./flake/home-builder.nix
            ./flake/system-builder.nix
            ./flake/deploy.nix
            ./flake/aspects.nix
            ./flake/flake-config.nix
            (inputs.import-tree [
              ./hosts
              ./overlays
              ./modules
              ./pkgs
              ./nvim
              ./common-aspects
            ])
          ];
          systems = [
            "x86_64-linux"
            "aarch64-linux"
          ];
          flake.nixosConfigurations = {
            mizora = mkSystem {
              system = "x86_64-linux";
              meta = {
                isRemote = false;
                isGraphical = true;
              };

              modules = [
                self.aspects.nixos.mizora.configuration
              ];
            };

            icarus = mkSystem {
              system = "x86_64-linux";

              meta = {
                isRemote = true;
                isGraphical = false;
              };
              modules = [
                self.aspects.nixos.icarus.configuration
              ];
            };

            badalchemy = mkSystem {
              system = "x86_64-linux";
              meta = {
                isRemote = true;
                isGraphical = false;
              };

              modules = [
                self.aspects.nixos.badalchemy.configuration
              ];
            };

            apollo = mkSystem {
              system = "x86_64-linux";

              meta = {
                isRemote = true;
                isGraphical = false;
              };

              modules = [
                inputs.nixos-hardware.nixosModules.common-gpu-intel
                self.aspects.nixos.apollo.configuration
              ];
            };
          };

          flake.homeConfigurations = {

            "menixator@mizora" =

              mkHome {
                system = "x86_64-linux";
                modules = [
                  self.aspects.home.common.fonts
                  self.aspects.home.common.kitty
                  self.aspects.home.common.ssh
                  self.aspects.home.mizora.configuration
                ];

                meta = {
                  isRemote = false;
                  isGraphical = true;
                };

                extraSpecialArgs = {

                };
              };

            "menixator@icarus" = mkHome {
              system = "x86_64-linux";

              meta = {
                isRemote = true;
                isGraphical = false;
              };

              modules = [ ];
            };

            # non-remote, non-graphical default config
            "menixator" = mkHome {
              system = "x86_64-linux";

              meta = {
                isRemote = false;
                isGraphical = false;
              };

              modules = [ ];
            };

            "menixator@badalchemy" = mkHome {
              system = "x86_64-linux";

              meta = {
                isRemote = true;
                isGraphical = false;
              };

              modules = [ ];
            };

            "menixator@apollo" = mkHome {
              system = "x86_64-linux";

              meta = {
                isRemote = true;
                isGraphical = false;
              };

              modules = [ ];
            };
          };

        }
      );
}
