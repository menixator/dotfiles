{
  inputs,
  self,
  withSystem,
  ...
}:
{
  perSystem =
    {
      pkgs,
      deploy-rs,
      system,
      ...
    }:
    {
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

      checks = deploy-rs.lib.deployChecks inputs.self.deploy;
    };

  flake.deploy.nodes =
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
            (inputs.nixpkgs.lib.info warningMessage self.homeConfigurations."${user}")
          else
            throw "could not find an appropriate home for '${systemName}' for user '${user}'"
        );

      mkDeployNode =
        systemName: config:
        let
          inherit (config.pkgs.stdenv.hostPlatform) system;
          nodeConfig = inputs.nixpkgs.lib.attrsets.filterAttrs (
            _k: v: v != null
          ) config.config.deploy.nodeConfig;
        in

        withSystem system (
          { deploy-rs, ... }:
          nodeConfig
          // {
            # always system first then home-manager
            profilesOrder = [
              "system"
              "home-manager"
            ];
            profiles = {
              system = {
                path = deploy-rs.lib.activate.nixos config;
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
                  path = deploy-rs.lib.activate.home-manager foundHome;
                  tempPath = foundHome.config.home.homeDirectory;
                };
            };
          }
        );
    in
    builtins.mapAttrs mkDeployNode self.nixosConfigurations;
}
