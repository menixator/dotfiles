{ inputs, self, ... }: {

  perSystem =
    {
      config,
      pkgs,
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
        programs.taplo.enable = true;

        package = inputs'.bleeding.legacyPackages.treefmt;

        settings = {
          # global.excludes = [];
          global.excludes = [
            # tack resolver should not be touched
            ".tack/default.nix"
          ];
          formatter = {
            deadnix.priority = 1;
            statix.priority = 2;
            nixfmt.priority = 3;

            taplo = {
              options = [
                "--option"
                "align_entries=true"
              ];
            };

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

      devShells.default = pkgs.mkShell {
        name = "dotfiles";
        packages = with pkgs; [
          nil
          nushell
          config.treefmt.build.wrapper
          inputs'.tack.packages.tack
        ];
        buildInputs = [ ];
        shellHook = config.pre-commit.installationScript + ''
          export PATH=$PATH:$PWD/bin/
        '';
        env.PRE_COMMIT_COLOR = "never";
      };
    };
}
