{
  description = "My NixOS config";
  inputs = {
    # use this for inconsequential stuff
    # no guarantee on when it will change.
    bleeding.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    # jellyfin 12.4, not yet in nixpkgs-unstable
    nixpkgs-jellyfin.url = "github:nixos/nixpkgs/4e080de6da3c94834baabef2530a1a21b4d7a3e6";

    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    nixos-hardware = {
      url = "github:nixos/nixos-hardware/master";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lancache = {
      url = "github:menixator/lancache.nix";
    };

    private = {
      url = "git+ssh://git@github.com/menixator/private.git?ref=main";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        utils.follows = "flake-utils";
        flake-compat.follows = "flake-compat";
      };
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs = {
        systems.follows = "systems";
        flake-parts.follows = "flake-parts";
      };
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
      };
    };

    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs = {
        systems.follows = "systems";
      };
    };

    # not a flake. its for compatiblity when you dont have flakes
    flake-compat = {
      url = "github:edolstra/flake-compat";
      flake = false;
    };

    systems.url = "github:nix-systems/default";

    exiled-exchange-2 = {
      url = "github:menixator/exiled-exchange-2.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pob-redux = {
      url = "github:menixator/pob-redux.nix";
      # TODO: when bun's new version lands in stable, this can follow nixpkgs
      inputs.nixpkgs.follows = "bleeding";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };

    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    # caesar = {
    #   url = "git+ssh://git@github.com/menixator/caesar.git?ref=main";
    #   inputs.nixpkgs.follows = "nixpkgs";
    #   inputs.flake-utils.follows = "flake-utils";
    #   inputs.pre-commit-hooks.follows = "git-hooks";
    # };

    topiary = {
      url = "github:tweag/topiary/v0.7.3";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        #rust-overlay.follows = "caesar/rust-overlay";
      };
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jellyfin-account-manager = {
      url = "git+ssh://git@github.com/fallenbagel/jellyfin-account-manager.git?ref=main";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
        git-hooks.follows = "git-hooks";
      };
    };

    import-tree.url = "github:denful/import-tree";
  };

  outputs =
    {
      nixos-hardware,
      flake-parts,
      ...
    }@attrs:
    flake-parts.lib.mkFlake { inputs = attrs; } (
      {
        self,
        inputs,
        mkNixosConfiguration,
        mkHomeManagerConfiguration,
        ...
      }:
      {
        imports = [
          inputs.treefmt-nix.flakeModule
          inputs.git-hooks.flakeModule
          inputs.flake-parts.flakeModules.modules
          inputs.home-manager.flakeModules.home-manager
          inputs.flake-parts.flakeModules.easyOverlay
          ./flake/mkNixosConfiguration.nix
          ./flake/mkHomeManagerConfiguration.nix
          ./flake/deploy.nix
          ./flake/aspects.nix
          ./flake/flake-config.nix
          (inputs.import-tree [
            ./nixos
            ./fp-hosts
            ./fp-overlays
            ./fp-modules
            ./fp-home
            ./fp-pkgs
            ./nvim
          ])
        ];
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
        flake.nixosConfigurations = {
          mizora = mkNixosConfiguration {
            system = "x86_64-linux";
            meta = {
              isRemote = false;
              isGraphical = true;
            };

            modules = [
              self.aspects.nixos.mizora.configuration
            ];
          };

          icarus = mkNixosConfiguration {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };
            modules = [
              self.aspects.nixos.icarus.configuration
            ];
          };

          badalchemy = mkNixosConfiguration {
            system = "x86_64-linux";
            meta = {
              isRemote = true;
              isGraphical = false;
            };

            modules = [
              self.aspects.nixos.badalchemy.configuration
            ];
          };

          apollo = mkNixosConfiguration {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            modules = [
              nixos-hardware.nixosModules.common-gpu-intel
              self.aspects.nixos.apollo.configuration
            ];
          };
        };

        flake.homeConfigurations = {

          "menixator@mizora" =

            mkHomeManagerConfiguration {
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

          "menixator@icarus" = mkHomeManagerConfiguration {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            modules = [ ];
          };

          # non-remote, non-graphical default config
          "menixator" = mkHomeManagerConfiguration {
            system = "x86_64-linux";

            meta = {
              isRemote = false;
              isGraphical = false;
            };

            modules = [ ];
          };

          "menixator@badalchemy" = mkHomeManagerConfiguration {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            modules = [ ];
          };

          "menixator@apollo" = mkHomeManagerConfiguration {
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
