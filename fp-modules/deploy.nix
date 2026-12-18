_: {
  flake.modules.nixos.deploy =
    { lib, ... }:
    let
      inherit (lib) types;
      inherit (lib) mkOption;
      inherit (types) nullOr;
    in
    {
      options.deploy.nodeConfig = {
        sshUser = mkOption {
          type = nullOr types.str;
          default = null;
        };

        user = mkOption {
          type = nullOr types.str;
          default = null;
        };

        sshOpts = mkOption {
          type = nullOr (types.listOf types.str);
          default = null;
        };

        fastConnection = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        autoRollback = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        confirmTimeout = mkOption {
          type = nullOr types.ints.u16;
          default = null;
        };

        activationTimeout = mkOption {
          type = nullOr types.ints.u16;
          default = null;
        };

        tempPath = mkOption {
          type = nullOr types.str;
          default = null;
        };

        magicRollback = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        sudo = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        remoteBuild = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        interactiveSudo = mkOption {
          type = nullOr types.bool;
          default = null;
        };

        hostname = mkOption {
          type = nullOr types.str;
          default = null;
        };
      };
    };
}
