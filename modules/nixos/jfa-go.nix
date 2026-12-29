{
  flake.modules.nixos.jfa-go =
    {
      config,
      pkgs,
      lib,
      ...
    }:

    with lib;

    let
      cfg = config.services.jfa-go;

    in
    {
      meta.maintainers = [ maintainers.fallenbagel ];

      options.services.jfa-go = {
        enable = mkEnableOption "Go binary for Jfa-go (Jellyfin Accounts Management Software";

        user = mkOption {
          type = types.str;
          default = "jfa-go";
          description = "User account under which Jfa-go runs.";
        };

        group = mkOption {
          type = types.str;
          default = "jfa-go";
          description = "Group under which Jfa-go runs.";
        };

        dataDir = mkOption {
          type = types.str;
          default = "/tmp/jfa-go";
          description = "The path to the Jfa-go data directory";
        };

        configFile = mkOption {
          type = types.str;
          default = "${cfg.dataDir}/config.ini";
          defaultText = "\${cfg.dataDir}/config.ini";
          description = "The path to the Jfa-go config file";
        };

        port = mkOption {
          type = types.port;
          default = 8056;
          description = "The port to host the web ui on";
        };

        host = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "The address to host the web ui on";
        };

        package = mkPackageOption pkgs "jfa-go" { };
      };

      config = mkIf cfg.enable {
        systemd.services.jfa-go = {
          description = "Jellyfin Account Management app written in go";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          wantedBy = [ "multi-user.target" ];
          #path = with pkgs; [ sqlite rsync ];
          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            Group = cfg.group;
            Umask = "0077";
            WorkingDirectory = "-${cfg.dataDir}";
            PreExecStart = "mkdir -p ${cfg.dataDir}";
            ExecStart =
              let
                maybeHost = optionalString (cfg.host != null) " -host ${cfg.host}";
              in
              "${cfg.package}/bin/jfa-go -data ${cfg.dataDir} -config ${cfg.configFile} -port ${builtins.toString cfg.port} ${maybeHost}";
            Restart = "on-failure";
            ProtectSystem = "true";
            LimitNOFILE = "1048576";
            # Security options:
            NoNewPrivileges = true;
            SystemCallArchitectures = "native";
            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictSUIDSGID = true;
            ProtectControlGroups = true;
            ProtectHostname = true;
            ProtectKernelLogs = true;
            ProtectKernelModules = true;
            ProtectKernelTunables = true;
            LockPersonality = true;
            PrivateTmp = true;
            SystemCallErrorNumber = "EPERM";
          };
        };

        users.users = mkIf (cfg.user == "jfa-go") {
          jfa-go = {
            inherit (cfg) group;
            isSystemUser = true;
          };
        };

        users.groups = mkIf (cfg.group == "jfa-go") { jfa-go = { }; };
      };
    };
}
