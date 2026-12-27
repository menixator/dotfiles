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
    flake-compat.url = "github:edolstra/flake-compat";
    flake-compat.flake = false;

    systems.url = "github:nix-systems/default";

    exiled-exchange-2.url = "github:menixator/exiled-exchange-2.nix";
    exiled-exchange-2.inputs.nixpkgs.follows = "nixpkgs";

    pob-redux.url = "github:menixator/pob-redux.nix";
    # TODO: when bun's new version lands in stable, this can follow nixpkgs
    pob-redux.inputs.nixpkgs.follows = "bleeding";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";

      };

    };
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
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

    topiary.url = "github:tweag/topiary/v0.7.3";
    topiary.inputs.nixpkgs.follows = "nixpkgs";
    #topiary.inputs.rust-overlay.follows = "caesar/rust-overlay";

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jellyfin-account-manager = {
      url = "git+ssh://git@github.com/fallenbagel/jellyfin-account-manager.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.git-hooks.follows = "git-hooks";
    };

    import-tree.url = "github:denful/import-tree";
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      nixos-hardware,
      private,
      flake-parts,
      ...
    }@attrs:
    let

      mkPkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
            packageOverrides = _pkgs: {
              # overrides go here
            };
          };
        };

      commonSystemModules = [
        #./common/sys/configuration.nix
        #./modules/acme-ext.nix
        #./deploy/user.nix
        # migrated
        #./overlays/nushell-wrapped.nix
        #sops.nixosModules.sops
        #private.nixosModules.hush
      ];

      commonHomeModules = [
      ];

      extraArgs = attrs // {
        inputs = attrs;
        inherit (private) hush;
        kit = import ./kit { inherit (attrs.nixpkgs) lib; };
      };

      # NOTE: system.extraDependencies adds stuff to the derivation without adding it
      # to the path anywhere

      relevantSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      nixpkgsMap = builtins.listToAttrs (
        map (system: {
          name = system;
          value = mkPkgsFor system;
        }) relevantSystems
      );

      #meta = {
      #  remote = false;
      #  arm = false;
      #  graphical = false;
      #};
      mkSystem =
        {
          # the system architecture
          system,
          meta,
          extraModules,
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = extraArgs // {
            inherit meta;
          };
          modules = commonSystemModules ++ extraModules;
        };

      mkHome =
        {
          # the system architecture
          system,
          meta,
          extraModules,
        }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgsMap."${system}";
          # Specify your home configuration modules here, for example,
          # the path to your home.nix.
          modules = commonHomeModules ++ extraModules;

          # Optionally use extraSpecialArgs
          # to pass through arguments to home.nix
          extraSpecialArgs = extraArgs // {
            inherit meta;
          };
        };

    in
    flake-parts.lib.mkFlake { inputs = attrs; } (
      {
        withSystem,
        self,
        inputs,
        lib,
        ...
      }:
      {
        imports = [
          inputs.treefmt-nix.flakeModule
          inputs.git-hooks.flakeModule
          inputs.flake-parts.flakeModules.modules
          inputs.home-manager.flakeModules.home-manager
          inputs.flake-parts.flakeModules.easyOverlay
          ./flake/deploy.nix
          ./flake/aspects.nix
          (inputs.import-tree [
            ./nixos
            ./fp-hosts
            ./fp-overlays
            ./fp-modules
            ./fp-home
            ./nvim
          ])
        ];
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
        flake.nixosConfigurations = {
          mizora = withSystem "x86_64-linux" (
            {
              pkgs,
              self',
              inputs',
              ...
            }:
            inputs.nixpkgs.lib.nixosSystem {
              inherit pkgs;

              specialArgs = {
                inherit
                  inputs
                  self
                  self'
                  inputs'
                  ;
                inherit (private) hush;
                kit = import ./kit { inherit (inputs.nixpkgs) lib; };

                meta = {
                  isRemote = false;
                  isGraphical = true;
                };
              };

              modules = [
                self.aspects.nixos.common.base
                inputs.disko.nixosModules.disko
                self.aspects.nixos.mizora.configuration
              ];
            }
          );

          icarus = mkSystem {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };
            extraModules = [
              self.aspects.nixos.common.base
              ./hosts/icarus/configuration.nix
            ];
          };

          badalchemy = mkSystem {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };
            extraModules = [
              self.aspects.nixos.common.base
              self.aspects.nixos.badalchemy.configuration
            ];
          };

          apollo = mkSystem {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            extraModules = [
              nixos-hardware.nixosModules.common-gpu-intel

              # temporary
              self.aspects.nixos.common.base
              ./hosts/apollo/configuration.nix
            ];
          };

          titan = mkSystem {
            system = "aarch64-linux";
            meta = {
              isRemote = true;
              isGraphical = false;
            };
            extraModules = [
              #"${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"

              # temporary
              self.aspects.nixos.common.base
              nixos-hardware.nixosModules.raspberry-pi-4
              ./hosts/titan/configuration.nix
              # sun4i-drm kernel module is not supposed to be added
              #https://github.com/NixOS/nixpkgs/issues/126755
              (_: {
                nixpkgs.overlays = [
                  (_final: super: {
                    makeModulesClosure = x: super.makeModulesClosure (x // { allowMissing = true; });
                  })
                ];
              })
            ];
          };
        };

        flake.homeConfigurations = {

          "menixator@mizora" = withSystem "x86_64-linux" (
            {
              pkgs,
              self',
              inputs',
              ...
            }:
            home-manager.lib.homeManagerConfiguration {

              inherit pkgs;

              extraSpecialArgs = {
                inherit
                  inputs
                  self
                  self'
                  inputs'
                  ;
                inherit (private) hush;
                kit = import ./kit { inherit (inputs.nixpkgs) lib; };

                meta = {
                  isRemote = false;
                  isGraphical = true;
                };
              };
              modules = [

                inputs.private.nixosModules.hush
                inputs.sops.homeManagerModules.sops
                inputs.nix-index-database.homeModules.nix-index
                inputs.nixvim.homeModules.nixvim
                self.modules.homeManager.less-colors

                self.aspects.home.nvim.base
                ./home/home.nix
                ./home/fonts.nix
                ./home/kitty.nix
                ./home/ssh.nix
                ./home/mizora.nix
              ];
            }
          );

          "menixator@icarus" = mkHome {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            extraModules = [ ./home/home.nix ];
          };

          "menixator@titan" = mkHome {
            system = "aarch64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            extraModules = [ ./home/home.nix ];
          };

          # non-remote, non-graphical default config
          "menixator" = mkHome {
            system = "x86_64-linux";

            meta = {
              isRemote = false;
              isGraphical = false;
            };

            extraModules = [ ./home/home.nix ];
          };

          "menixator@badalchemy" = mkHome {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            extraModules = [ ./home/home.nix ];
          };

          "menixator@apollo" = mkHome {
            system = "x86_64-linux";

            meta = {
              isRemote = true;
              isGraphical = false;
            };

            extraModules = [ ./home/home.nix ];
          };
        };

        perSystem =
          {
            config,
            pkgs,
            inputs',
            system,
            ...
          }:
          {
            _module.args.pkgs = import inputs.nixpkgs {
              inherit system;
              config.allowUnfree = true;
              overlays = [
                self.overlays.default
                # FIXME: potentialy breaks other rust packages?
                inputs.rust-overlay.overlays.default
                inputs.nixvim.overlays.default
              ];
            };

            treefmt = {
              # Used to find the project root
              projectRootFile = "flake.nix";
              programs.nixfmt = {
                # This uses the version from Nixpkgs instead of the local one,
                # which would require building the package to get a development shell
                enable = true;
                package = pkgs.nixfmt;
              };
              programs.statix.enable = true;
              programs.deadnix.enable = true;

              package = inputs'.bleeding.legacyPackages.treefmt;

              settings = {
                # global.excludes = [];
                formatter = {
                  deadnix.priority = 1;
                  statix.priority = 2;
                  nixfmt.priority = 3;
                };
              };
            };

            pre-commit.settings = {
              src = ./.;
              hooks = {
                convco.enable = true;
                treefmt.enable = true;
                treefmt.package = config.treefmt.build.wrapper;
              };
            };

            checks = inputs.deploy-rs.lib.${system}.deployChecks inputs.self;

            devShells.default = pkgs.mkShell {
              name = "dotfiles";
              packages = with pkgs; [
                nil
                nushell
                config.treefmt.build.wrapper
              ];
              buildInputs = [ ];
              shellHook = config.pre-commit.installationScript + ''
                export PATH=$PATH:$PWD/bin/
              '';
              env.PRE_COMMIT_COLOR = "never";
            };
          };

      }
    );
}
