{
  description = "My nixpkg config";
  inputs = {
    #nixpkgs.url = "github:nixos/nixpkgs/nixos-22.05";
    #nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    #nixpkgs.url = "github:nixos/nixpkgs/nixos-22.11";
    #nixpkgs.url = "github:nixos/nixpkgs/nixos-23.05";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-23.11";


    #neovim-nightly-overlay = {
    #  url = "github:nix-community/neovim-nightly-overlay";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    nixos-hardware = { url = "github:nixos/nixos-hardware/master"; };

    home-manager = {
      #url = "github:nix-community/home-manager/release-23.05";
      url = "github:nix-community/home-manager/release-23.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nft-firewall = {
      url = "github:menixator/nixos-nftables";
      #url = "github:menixator/nixos-nftables";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";

    };

    private = {
      url = "git+ssh://git@github.com/menixator/private.git?ref=main";
      #type = "github";
      #host = "github.com";
      #owner = "menixator";
      #repo = "private";
    };

    firefly.url = "github:timhae/firefly";
    firefly.inputs.nixpkgs.follows = "nixpkgs";

    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";

    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { self
    , nixpkgs
    , home-manager
    , nft-firewall
    , sops
    , nixos-hardware
    , private
    , deploy-rs
    , firefly
    , rust-overlay
    , ...
    }@attrs:

    let
      aarch64 = "aarch64-linux";
      x86 = "x86_64-linux";

      mkPkgsFor = system:
        import nixpkgs {
          inherit system;
          config = { allowUnfree = true; };
        };

      deploy-rs-x86 = import nixpkgs {
        system = x86;
        overlays =
          let pkgs = mkPkgsFor x86;
          in
          [
            deploy-rs.overlay
            (self: super: {
              deploy-rs = {
                inherit (pkgs) deploy-rs;
                lib = super.deploy-rs.lib;
              };
            })
          ];
      };

      deploy-rs-aarch64 = import nixpkgs {
        system = aarch64;
        overlays =
          let pkgs = mkPkgsFor aarch64;
          in
          [
            deploy-rs.overlay
            (self: super: {
              deploy-rs = {
                inherit (pkgs) deploy-rs;
                lib = super.deploy-rs.lib;
              };
            })
          ];
      };

      commonSysModules = [
        ./common/sys/configuration.nix
        sops.nixosModules.sops
        firefly.nixosModules.firefly-iii
        { nixpkgs.overlays = [ firefly.overlays.default ]; }
      ];

      # path can be from the root of the flake
      # something to take care is when import' is called with a relative path,
      # nix will first expand it at the call site so when it gets here, it will
      # already be an absolute path. so you won't get the import you wanted.
      # using absolute paths is better.

      # import' /hosts/.../somefile.nix
      import' = path:

        let pathAsString = (builtins.toString path);
        in
        if (builtins.substring 0 1 pathAsString) != "." then


          import (./. + path) else
          throw ''
            import' was called with a relative path. this is likely a mistake. 
            import' "${path}"
          '';



      extraArgs = attrs // {
        inputs = attrs;
        inherit import';
      };

    in
    rec {

      formatter.x86_64-linux = (mkPkgsFor x86).nixpkgs-fmt;
      formatter."${aarch64}" = (mkPkgsFor aarch64).nixpkgs-fmt;

      nixosConfigurations.titan = nixpkgs.lib.nixosSystem {
        system = aarch64;
        specialArgs = extraArgs;
        modules = commonSysModules ++ [

          #"${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
          { nixpkgs.overlays = [ (import rust-overlay) ]; }

          private.nixosModules.hush
          nixos-hardware.nixosModules.raspberry-pi-4
          private.nixosModules.x-client
          ./deploy/user.nix
          ./hosts/titan/configuration.nix
          # sun4i-drm kernel module is not supposed to be added
          #https://github.com/NixOS/nixpkgs/issues/126755
          ({ pkgs, ... }: {

            nixpkgs.overlays = [
              (final: super: {
                makeModulesClosure = x:
                  super.makeModulesClosure (x // { allowMissing = true; });
              })
            ];

          })
        ];
      };

      images.titan = nixosConfigurations.titan.config.system.build.sdImage;

      nixosConfigurations.athena = nixpkgs.lib.nixosSystem {
        system = x86;
        specialArgs = extraArgs;

        modules = commonSysModules ++ [


          ./hosts/athena/configuration.nix
          nixos-hardware.nixosModules.system76
          nixos-hardware.nixosModules.common-gpu-intel
          nixos-hardware.nixosModules.common-gpu-nvidia-nonprime

        ];
      };

      nixosSummary.athena = ((nixosSystem:
        let
          mkIf = (b: v: if b then v else null);
          derivationToName = drv: drv.name;
          derivationToVersion = drv: drv.version;
          derivationsToName = map (v: v.name);

          cfg = nixosSystem.config;

          fetchProp = value: propName:
            if value ? "${ propName }" then value."${propName}" else null;
        in
        {
          hostname = cfg.networking.hostName;
          system.nixos = cfg.system.nixos;

          # linux kernel information
          kernel.version = cfg.boot.kernelPackages.kernel.version;
          kernel.args = cfg.boot.kernelParams;
          kernel.modules.blacklisted = cfg.boot.blacklistedKernelModules;
          kernel.modules.extra = map (v: v.name) cfg.boot.extraModulePackages;
          kernel.modules.base = cfg.boot.kernelModules;

          nvidia.driverVersion = cfg.hardware.nvidia.package.version;
          nvidia.prime =
            let prime = cfg.hardware.nvidia.prime;
            in
            mkIf
              (prime.sync.enable || prime.offload.enable || prime.reverseSync.enable)
              cfg.hardware.nvidia.prime;
          nvidia.inferredPrimeMode =
            let prime = cfg.hardware.nvidia.prime;
            in
            mkIf
              (prime.sync.enable || prime.offload.enable || prime.reverseSync.enable)
              (
                if prime.sync.enable then "Sync" else if prime.offload.enable then "Offload" else if prime.reverseSync.enable then "ReverseSync" else "<unknown>"
              );

          hwAccel.openglPackages = derivationsToName cfg.hardware.opengl.extraPackages;

          hwAccel.env =

            let env = cfg.environment.variables;
            in
            {
              LIBVA_DRIVER_NAME = fetchProp env "LIBVA_DRIVER_NAME";
              VDPAU_DRIVER = fetchProp env "VDPAU_DRIVER";
              ONEVPL_SEARCH_PATH = fetchProp env "ONEVPL_SEARCH_PATH";
            };

          hwAccel.sessionVariables =
            let env = cfg.environment.sessionVariables;
            in
            {
              LIBVA_DRIVER_NAME = fetchProp env "LIBVA_DRIVER_NAME";
              VDPAU_DRIVER = fetchProp env "VDPAU_DRIVER";
              ONEVPL_SEARCH_PATH = fetchProp env "ONEVPL_SEARCH_PATH";
            };

          xserver.videoDrivers = cfg.services.xserver.videoDrivers;

        })
        self.nixosConfigurations.apollo
      );

      nixosConfigurations.artemis = nixpkgs.lib.nixosSystem {
        system = x86;
        specialArgs = attrs // { inputs = attrs; };
        modules = commonSysModules ++ [ ./hosts/artemis/configuration.nix ];
      };

      nixosConfigurations.badalchemy = nixpkgs.lib.nixosSystem {
        system = x86;
        specialArgs = extraArgs;
        modules = commonSysModules ++ [

          { nixpkgs.overlays = [ (import rust-overlay) ]; }
          private.nixosModules.hush
          ./deploy/user.nix
          ./hosts/badalchemy/configuration.nix
          private.nixosModules.x-server
        ];
      };

      nixosConfigurations.apollo = nixpkgs.lib.nixosSystem {
        system = x86;
        specialArgs = extraArgs;
        modules = commonSysModules ++ [
          private.nixosModules.hush
          nixos-hardware.nixosModules.common-gpu-intel
          ./deploy/user.nix
          ./hosts/apollo/configuration.nix
        ];
      };

      homeConfigurations."menixator@athena" =
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgsFor x86;
          # Specify your home configuration modules here, for example,
          # the path to your home.nix.
          modules = [
            private.nixosModules.hush
            sops.homeManagerModules.sops
            ./home/home.nix
            ./home/graphical.nix
          ];

          # Optionally use extraSpecialArgs
          # to pass through arguments to home.nix
          extraSpecialArgs = extraArgs;
        };

      homeConfigurations.menixator = home-manager.lib.homeManagerConfiguration {
        pkgs = mkPkgsFor x86;
        # Specify your home configuration modules here, for example,
        # the path to your home.nix.
        modules = [
          private.nixosModules.hush
          ./home/home.nix
          sops.homeManagerModules.sops
        ];

        # Optionally use extraSpecialArgs
        # to pass through arguments to home.nix
        extraSpecialArgs = extraArgs;

      };

      homeConfigurations."menixator@apollo" =
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgsFor x86;
          # Specify your home configuration modules here, for example,
          # the path to your home.nix.
          modules = [
            private.nixosModules.hush
            ./home/home.nix
            ./home/storage-ssh.nix
            sops.homeManagerModules.sops
          ];

          # Optionally use extraSpecialArgs
          # to pass through arguments to home.nix
          extraSpecialArgs = extraArgs;
        };

      homeConfigurations."menixator@titan" =
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgsFor aarch64;
          # Specify your home configuration modules here, for example,
          # the path to your home.nix.
          modules = [ ./home/home.nix sops.homeManagerModules.sops ];

          # Optionally use extraSpecialArgs
          # to pass through arguments to home.nix
          extraSpecialArgs = extraArgs;
        };

      deploy.nodes.badalchemy = {
        #sshOpts = [ "-p" "2221" ];
        hostname = "badalchemy";
        fastConnection = true;
        profiles = {
          system = {
            sshUser = "deploy";
            path = deploy-rs-x86.deploy-rs.lib.activate.nixos
              self.nixosConfigurations.badalchemy;
            user = "root";
            remoteBuild = true;
            tempPath = "/home/deploy/.tmp";
          };
          home-manager = {
            sshUser = "deploy";
            user = "menixator";
            profilePath =
              "/home/menixator/.local/state/nix/profiles/home-manager";
            path = deploy-rs-x86.deploy-rs.lib.activate.home-manager
              self.homeConfigurations.menixator;
            remoteBuild = true;
            tempPath = "/home/menixator/.cache/deploy-rs";
          };
        };
      };



      deploy.nodes.apollo = {
        #sshOpts = [ "-p" "2221" ];
        hostname = "apollo";
        fastConnection = true;
        profiles = {
          system = {
            sshUser = "deploy";
            path = deploy-rs-x86.deploy-rs.lib.activate.nixos
              self.nixosConfigurations.apollo;
            user = "root";
            remoteBuild = true;
            tempPath = "/home/deploy/.tmp";
          };

          home-manager = {
            sshUser = "deploy";
            user = "menixator";
            profilePath =
              "/home/menixator/.local/state/nix/profiles/home-manager";
            path = deploy-rs-x86.deploy-rs.lib.activate.home-manager
              self.homeConfigurations."menixator@apollo";
            remoteBuild = true;
            tempPath = "/home/deploy/.tmp";
          };
        };
      };

      deploy.nodes.titan = {
        #sshOpts = [ "-p" "2221" ];
        hostname = "titan";
        fastConnection = true;
        profiles = {
          system = {
            sshUser = "deploy";
            path = deploy-rs-aarch64.deploy-rs.lib.activate.nixos
              self.nixosConfigurations.titan;
            user = "root";
            tempPath = "/home/deploy/.tmp";
          };
        };
      };

      checks = builtins.mapAttrs
        (system: deployLib: deployLib.deployChecks self.deploy)
        deploy-rs.lib;
    };

}
