{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.services.crowdsec;
  format = pkgs.formats.yaml { };
  configFile = format.generate "crowdsec.yaml" cfg.settings;

  pkg = cfg.package;

  defaultPatterns = lib.mapAttrs (
    name: _value: lib.mkDefault "${pkg}/share/crowdsec/config/patterns/${name}"
  ) (builtins.readDir "${pkg}/share/crowdsec/config/patterns");

  patternsDir = pkgs.runCommandNoCC "crowdsec-patterns" { } ''
    mkdir -p $out
    ${lib.concatStringsSep "\n" (
      lib.attrValues (
        lib.mapAttrs (k: v: ''
          ln -sf ${v} $out/${k}
        '') cfg.patterns
      )
    )}
  '';

  user = "crowdsec";
  group = "crowdsec";
  stateDir = "/var/lib/crowdsec";
  dataDir = "${stateDir}/data";
  hubDir = "${stateDir}/hub";

in
{
  options.services.crowdsec = with lib; {
    enable = mkEnableOption "CrowSec Security Engine";

    package = mkOption {
      description = "The crowdsec package to use in this module";
      type = types.package;
      default = pkgs.crowdsec;
    };

    collections = mkOption {
      description = "The crowdsec collections to install";
      type = types.listOf types.package;
      default = [ ];
    };

    name = mkOption {
      type = types.str;
      description = mdDoc ''
        Name of the machine when registering it at the central or local api.
      '';
      default = config.networking.hostName;
    };
    enrollKeyFile = mkOption {
      description = mdDoc ''
        The file containing the enrollment key used to enroll the engine at the central api console.
        See <https://docs.crowdsec.net/docs/next/console/enrollment/#where-can-i-find-my-enrollment-key> for details.
      '';
      type = types.nullOr types.path;
      default = null;
    };
    acquisitions = mkOption {
      type = with types; listOf format.type;
      default = { };
      description = mdDoc ''
        A list of acquisition specifications, which define the data sources you want to be parsed.
        See <https://docs.crowdsec.net/u/getting_started/post_installation/acquisition_new> for details.
      '';
      example = [
        {
          source = "journalctl";
          journalctl_filter = [ "_SYSTEMD_UNIT=sshd.service" ];
          labels.type = "syslog";
        }
      ];
    };
    patterns = mkOption {
      description = mdDoc ''
        A set of pattern files for parsing logs, in the form "type" to file containing the corresponding GROK patterns.
        All default patterns are automatically included.
        See <https://github.com/crowdsecurity/crowdsec/tree/master/config/patterns>.
      '';
      type = types.attrsOf types.pathInStore;
      default = { };
      example = lib.literalExpression ''
        { ssh = ./patterns/ssh;}
      '';
    };
    settings = mkOption {
      description = mdDoc ''
        Settings for Crowdsec. Refer to the defaults at
        <https://github.com/crowdsecurity/crowdsec/blob/master/config/config.yaml>.
      '';

      type = lib.types.submodule { freeformType = format.type; };

      default = { };
    };
    allowLocalJournalAccess = mkOption {
      description = mkDoc ''
        Allow acquisitions from local systemd-journald.
        For details, see <https://doc.crowdsec.net/docs/data_sources/journald>.
      '';
      type = types.bool;
      default = false;
    };
  };
  config =
    let
      cscli = pkgs.writeScriptBin "cscli" ''
        #!${pkgs.runtimeShell}
        set -eu
        set -o pipefail

        # cscli needs crowdsec on it's path in order to be able to run `cscli explain`
        export PATH=$PATH:${lib.makeBinPath [ pkg ]}

        exec ${pkg}/bin/cscli -c=${configFile} "''${@}"
      '';
    in
    lib.mkIf cfg.enable {
      services.crowdsec.patterns = defaultPatterns;

      services.crowdsec.settings =
        let
          inherit (lib) mkDefault;

          configDir = pkgs.symlinkJoin {
            name = "crowdsec-config";
            paths = cfg.collections;

          };
        in
        {
          common = {
            daemonize = mkDefault false;
            log_media = mkDefault "stdout";
          };
          config_paths = {
            index_path = mkDefault "${pkgs.crowdsec-hub}/.index.json";
            simulation_path = mkDefault "${pkg}/share/crowdsec/config/simulation.yaml";
            config_dir = mkDefault "${configDir}";
            data_dir = mkDefault dataDir;
            hub_dir = mkDefault hubDir;
            pattern_dir = mkDefault patternsDir;
          };
          db_config = {
            type = mkDefault "sqlite";
            db_path = mkDefault "${dataDir}/crowdsec.db";
            use_wal = mkDefault true;
          };
          crowdsec_service = {
            enable = mkDefault true;
            acquisition_dir =
              let
                yamlFiles = map (format.generate "acquisition.yaml") cfg.acquisitions;
                dir = pkgs.runCommand "crowdsec-acquisitions" { } ''
                  mkdir -p $out
                  cp ${lib.concatStringsSep " " yamlFiles} $out
                '';
              in
              mkDefault dir;
          };
          api = {
            client = {
              credentials_path = mkDefault "${stateDir}/local_api_credentials.yaml";
            };
            server = {
              enable = mkDefault true;
              listen_uri = mkDefault "127.0.0.1:8080";

              console_path = mkDefault "${stateDir}/console.yaml";
              profiles_path = mkDefault "${pkg}/share/crowdsec/config/profiles.yaml";

              #online_client.credentials_path =  "${stateDir}/online_api_credentials.yaml";
            };
          };

          prometheus = {
            enabled = mkDefault true;
            level = mkDefault "full";
            listen_addr = mkDefault "127.0.0.1";
            listen_port = mkDefault 6060;
          };
        };

      environment = {
        systemPackages = [ cscli ];
      };

      systemd.packages = [ pkg ];

      systemd.services = {

        crowdsec = {
          description = "CrowdSec is a free, modern & collaborative behavior detection engine, coupled with a global IP reputation network.";

          path = [ cscli ];

          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          serviceConfig = with lib; {
            User = "crowdsec";
            Group = "crowdsec";
            Restart = "on-failure";

            LimitNOFILE = 65536;

            CapabilityBoundingSet = [ ];

            NoNewPrivileges = true;
            LockPersonality = true;
            RemoveIPC = true;

            ReadWritePaths = [ stateDir ];
            ProtectSystem = "strict";

            PrivateUsers = true;
            ProtectHome = true;
            PrivateTmp = true;

            PrivateDevices = true;
            ProtectHostname = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectControlGroups = true;

            ProtectProc = "invisible";
            ProcSubset = mkIf (!cfg.allowLocalJournalAccess) "pid";

            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictSUIDSGID = true;

            SystemCallFilter = [
              "@system-service"
              "@network-io"
            ];
            SystemCallArchitectures = [ "native" ];
            SystemCallErrorNumber = "EPERM";

            ExecPaths = [ "/nix/store" ];
            NoExecPaths = [ "/" ];

            ExecStart = "${pkg}/bin/crowdsec -c ${configFile}";
            ExecStartPre =
              let
                script =
                  pkgs.writeScriptBin "crowdsec-setup"
                    #bash
                    ''
                      #!${pkgs.runtimeShell}
                      set -eu
                      set -o pipefail

                      if [ ! -s "${cfg.settings.api.client.credentials_path}" ]; then
                        cscli machine add "${cfg.name}" --auto
                      fi

                      ${lib.optionalString cfg.settings.api.server.enable ''
                        # if ! grep -q password "$\{cfg.settings.api.server.online_client.credentials_path}" ]; then
                        #   cscli capi register
                        # fi

                        # cscli hub update

                        ${lib.optionalString (cfg.enrollKeyFile != null) ''
                          if [ ! -e "${cfg.settings.api.server.console_path}" ]; then
                            cscli console enroll "$(cat ${cfg.enrollKeyFile})" --name ${cfg.name}
                          fi
                        ''}
                      ''}
                    '';
              in
              [ "${script}/bin/crowdsec-setup" ];
          };
        };
      };
      systemd.tmpfiles.rules = [
        "d '${stateDir}' 0750 ${user} ${group} - -"
        "d '${dataDir}' 0750 ${user} ${group} - -"
        "d '${hubDir}' 0750 ${user} ${group} - -"
        # "f '${cfg.settings.api.server.online_client.credentials_path}' 0750 ${user} ${group} - -"
        "f '${cfg.settings.config_paths.index_path}' 0750 ${user} ${group} - -"
      ];
      users.users.${user} = {
        name = user;
        description = "Crowdsec service user";
        isSystemUser = true;
        inherit group;
        extraGroups = lib.mkIf cfg.allowLocalJournalAccess [ "systemd-journal" ];
      };

      users.groups.${group} = { };
    };
}
