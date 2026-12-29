{ inputs, self, ... }: {

  perSystem =
    {
      config,
      pkgs,
      deploy-rs,
      inputs',
      system,
      lib,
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

      _module.args.deploy-rs =
        (import inputs.nixpkgs {
          inherit system;
          overlays = [
            inputs.deploy-rs.overlays.default
            (_self: super: {
              deploy-rs = {
                inherit (pkgs) deploy-rs;
                lib = super.deploy-rs.lib;
              };
            })
          ];
        }).deploy-rs;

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
            nufmt = {
              priority = 4;
              command = lib.getExe pkgs.nufmt;
              options = [ "--shebang" ];
              includes = [
                "*.nu"
                "bin/*"
              ];

            };
          };
        };
      };

      pre-commit.settings = {
        src = ../.;
        hooks = {
          convco.enable = true;
          treefmt.enable = true;
          treefmt.package = config.treefmt.build.wrapper;
        };
      };

      checks = deploy-rs.lib.deployChecks inputs.self.deploy;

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
