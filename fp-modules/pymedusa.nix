{
  flake.aspects.nixos.apollo.pymedusa =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    with lib;
    let
      cfg = config.services.pymedusa;
    in
    {
      meta.maintainers = [ maintainers.fallenbagel ];

      options.services.pymedusa = {
        enable = mkEnableOption "Automatic Video Library Manager for TV Shows. It watches for new episodes of your favorite shows, and when they are posted it does its magic.";

        pidfile = mkOption {
          type = types.str;
          default = "/var/run/pymedusa/medusa.pid";
          description = "Path to store PID file";
        };

        dataDir = mkOption {
          type = types.str;
          default = "/var/lib/pymedusa";
          description = "Data directory where sickbeard.db, cache and logs are stored";
        };

        openFirewall = mkOption {
          type = types.bool;
          default = false;
          description = ''
            Open ports in the firewall for the Pymedusa web interface
          '';
        };

        user = mkOption {
          type = types.str;
          default = "pymedusa";
          description = "User account under which Pymedusa runs.";
        };

        group = mkOption {
          type = types.str;
          default = "pymedusa";
          description = "Group under which Pymedusa runs.";
        };

        package = mkPackageOption pkgs "pymedusa" { };
      };

      config = mkIf cfg.enable {
        systemd.tmpfiles.rules = [ "d '${cfg.dataDir}' 0700 ${cfg.user} ${cfg.group} - -" ];

        systemd.services.pymedusa = {
          description = "Pymedusa Daemon Service";
          wantedBy = [ "multi-user.target" ];
          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            Group = cfg.group;
            ExecStart = "${cfg.package}/bin/pymedusa -q --nolaunch --datadir ${config.services.pymedusa.dataDir}";
            Restart = "on-failure";
            ProtectSystem = "false";
            StateDirectory = "pymedusa";
            PrivateTmp = true;
            LimitNOFILE = "1048576";
          };
        };

        networking.firewall = mkIf cfg.openFirewall { allowedTCPPorts = [ 8081 ]; };

        users.users = mkIf (cfg.user == "pymedusa") {
          pymedusa = {
            isSystemUser = true;
            inherit (cfg) group;
            home = cfg.dataDir;
            uid = 1003;
          };
        };

        users.groups = mkIf (cfg.group == "pymedusa") { pymedusa.gid = 1003; };
      };
    };
}
