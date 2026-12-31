{
  flake.modules.nixos.apm-server =
    {
      config,
      lib,
      self,
      pkgs,
      bleeding,
      ...
    }:

    with lib;

    let
      cfg = config.services.apm-server;

      yamlFormat = pkgs.formats.yaml { };
      configFile = yamlFormat.generate "apm-server.yml" cfg.settings;
    in

    {
      options = {
        services.apm-server = {
          enable = mkEnableOption "Elastic APM Server";

          package = mkOption {
            type = types.package;
            default = pkgs.callPackage "${self}/pkgs/apm-server.nix" {
              inherit (bleeding.legacyPackages.${pkgs.system}) go;
            };
            defaultText = literalExpression "pkgs.apm-server";
            description = "The APM Server package to use.";
          };

          dataDir = mkOption {
            type = types.path;
            default = "/var/lib/apm-server";
            description = "Data directory for APM Server.";
          };

          user = mkOption {
            type = types.str;
            default = "apm-server";
            description = "User account under which APM Server runs.";
          };

          group = mkOption {
            type = types.str;
            default = "apm-server";
            description = "Group under which APM Server runs.";
          };

          settings = mkOption {
            inherit (yamlFormat) type;
            default = {
              apm-server = {
                host = "localhost:8200";
                ssl.enabled = false;
              };
              output.elasticsearch = {
                hosts = [ "localhost:9200" ];
              };
              logging = {
                level = "info";
                to_files = true;
                files = {
                  path = "/var/log/apm-server";
                  name = "apm-server";
                  keepfiles = 7;
                  permissions = "0644";
                };
              };
            };
            description = "Configuration for APM Server. See upstream documentation for supported values.";
          };

          extraArgs = mkOption {
            type = types.listOf types.str;
            default = [ ];
            description = "Extra command line arguments to pass to apm-server.";
          };
        };
      };

      config = mkIf cfg.enable {
        users.users.${cfg.user} = {
          description = "APM Server service user";
          uid = config.ids.uids.apm-server or null;
          inherit (cfg) group;
          isSystemUser = true;
        };

        users.groups.${cfg.group} = {
          gid = config.ids.gids.apm-server or null;
        };

        systemd.tmpfiles.rules = [
          "d '${cfg.dataDir}' 0750 ${cfg.user} ${cfg.group} - -"
          "d '/var/log/apm-server' 0750 ${cfg.user} ${cfg.group} - -"
        ];

        systemd.services.apm-server = {
          description = "Elastic APM Server";
          wantedBy = [ "multi-user.target" ];
          after = [ "network.target" ];
          serviceConfig = {
            User = cfg.user;
            Group = cfg.group;
            WorkingDirectory = cfg.dataDir;
            ExecStart = "${cfg.package}/bin/apm-server -c ${configFile} --path.data ${cfg.dataDir} ${concatStringsSep " " cfg.extraArgs}";
            Restart = "always";
            RestartSec = "10s";

            # Security settings
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            ReadWritePaths = [
              cfg.dataDir
              "/var/log/apm-server"
            ];
            CapabilityBoundingSet = "";
            SystemCallArchitectures = "native";
            SystemCallFilter = [
              "@system-service"
              "~@privileged"
            ];
          };
        };

      };
    };
}
