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

  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      sops,
      nixos-hardware,
      private,
      deploy-rs,
      git-hooks,
      treefmt-nix,
      nix-index-database,
      bleeding,
      disko,
      rust-overlay,
      ...
    }@attrs:
    let
      summarize = import ./summarize;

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
        ./common/sys/configuration.nix
        ./modules/acme-ext.nix
        ./deploy/user.nix
        ./overlays/nushell-wrapped.nix
        sops.nixosModules.sops
        private.nixosModules.hush
      ];

      commonHomeModules = [
        private.nixosModules.hush
        sops.homeManagerModules.sops
        nix-index-database.homeModules.nix-index
        ./home/modules/less-colors.nix
        ./overlays/nushell-wrapped.nix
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

      deploypkgsMap = builtins.listToAttrs (
        map (
          system:
          let
            pkgs = nixpkgsMap."${system}";

            deployLibOverlay = _self: super: {
              deploy-rs = {
                inherit (pkgs) deploy-rs;
                inherit (super.deploy-rs) lib;
              };
            };
          in
          {
            name = system;
            value = import nixpkgs {
              inherit system;

              overlays = [
                deploy-rs.overlays.default
                deployLibOverlay
              ];
            };
          }
        ) relevantSystems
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
      treefmtEval = builtins.listToAttrs (
        map (
          system:

          let
            pkgs = nixpkgs.legacyPackages."${system}";
            treefmtEval = treefmt-nix.lib.evalModule pkgs {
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

              package = bleeding.legacyPackages.${system}.treefmt;

              settings = {
                # global.excludes = [];
                formatter.deadnix.priority = 1;
                formatter.statix.priority = 2;
                formatter.nixfmt.priority = 3;
              };
            };
          in
          {
            name = system;
            value = treefmtEval;
          }
        ) relevantSystems
      );

    in
    rec {

      formatter = builtins.listToAttrs (
        map (system: {
          name = system;
          value = treefmtEval.${system}.config.build.wrapper;
        }) relevantSystems
      );

      images.titan = nixosConfigurations.titan.config.system.build.sdImage;

      nixosSummary.titan = summarize self.nixosConfigurations.titan;
      nixosSummary.apollo = summarize self.nixosConfigurations.apollo;
      nixosSummary.mizora = summarize self.nixosConfigurations.mizora;

      nixosConfigurations = {

        mizora = mkSystem {
          system = "x86_64-linux";

          meta = {
            isRemote = false;
            isGraphical = true;
          };
          extraModules = [
            disko.nixosModules.disko
            {
              nixpkgs.overlays = [ rust-overlay.overlays.default ];
            }
            ./hosts/mizora/configuration.nix

          ];

        };

        icarus = mkSystem {
          system = "x86_64-linux";

          meta = {
            isRemote = true;
            isGraphical = false;
          };
          extraModules = [ ./hosts/icarus/configuration.nix ];
        };

        badalchemy = mkSystem {
          system = "x86_64-linux";

          meta = {
            isRemote = true;
            isGraphical = false;
          };
          extraModules = [
            ./hosts/badalchemy/configuration.nix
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

      homeConfigurations = {

        "menixator@mizora" = mkHome {
          system = "x86_64-linux";

          meta = {
            isRemote = false;
            isGraphical = true;
          };

          extraModules = [
            ./home/home.nix
            ./home/fonts.nix
            ./home/kitty.nix
            ./home/ssh.nix
            ./home/mizora.nix
          ];
        };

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

      deploy = {
        nodes =
          let
            deployConfig = {
              primaryUser = "menixator";
            };

            findHomeForSystem =
              systemName: user:
              let
                warningMessage = ''
                  could not find homeConfigurations.'${user}@${systemName}'.
                  falling back to homeConfigurations."${user}" for '${systemName}'
                '';
              in
              self.homeConfigurations."${user}@${systemName}" or (
                if self.homeConfigurations ? "${user}" then
                  (nixpkgs.lib.info warningMessage self.homeConfigurations."${user}")
                else
                  throw "could not find an appropriate home for '${systemName}' for user '${user}'"
              );

            mkDeployNode =
              systemName: config:
              let
                inherit (config.pkgs.stdenv.hostPlatform) system;
                deploy = deploypkgsMap."${system}".deploy-rs;
                nodeConfig = nixpkgs.lib.attrsets.filterAttrs (_k: v: v != null) config.config.deploy.nodeConfig;
              in
              nodeConfig
              // {
                # always system first then home-manager
                profilesOrder = [
                  "system"
                  "home-manager"
                ];
                profiles = {
                  system = {
                    path = deploy.lib.activate.nixos config;
                  };

                  home-manager =
                    let
                      foundHome = findHomeForSystem systemName deployConfig.primaryUser;
                    in
                    {
                      user = foundHome.config.home.username;
                      # This is the local profile for the user
                      # $XDG_STATE_HOME/nix/profiles
                      # https://nix.dev/manual/nix/2.22/command-ref/files/profiles#profiles
                      profilePath = "${foundHome.config.xdg.stateHome}/nix/profiles/deployable-home";
                      path = deploy.lib.activate.home-manager foundHome;
                      tempPath = foundHome.config.home.homeDirectory;
                    };
                };
              };
          in
          builtins.mapAttrs mkDeployNode self.nixosConfigurations;
      };

      checks = builtins.mapAttrs (
        system: deployLib:
        {
          pre-commit-check = git-hooks.lib.${system}.run {
            src = ./.;
            hooks = {
              convco.enable = true;
              treefmt.enable = true;
              treefmt.package = treefmtEval.${system}.config.build.wrapper;
            };
          };

        }
        // (deployLib.deployChecks self.deploy)
      ) deploy-rs.lib;

      devShells = builtins.mapAttrs (system: pkgs: {
        default = pkgs.mkShell {
          name = "dotfiles";
          packages = with pkgs; [
            nil
            nushell
            treefmtEval.${system}.config.build.wrapper
          ];
          buildInputs = [ ];
          shellHook = self.checks.${system}.pre-commit-check.shellHook + ''
            export PATH=$PATH:$PWD/bin/
          '';
          env.PRE_COMMIT_COLOR = "never";

        };
      }) nixpkgsMap;

    };
}
