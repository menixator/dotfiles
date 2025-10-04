{
  config,
  lib,
  pkgs,
  self,
  ...
}:

with lib;

let
  cfg = config.services.elasticsearch;
  yaml = pkgs.formats.yaml { };

  configDir = cfg.dataDir + "/config";

  elasticsearchYml = yaml.generate "elasticsearch.yml" cfg.config;

  loggingConfigFilename = "log4j2.properties";
  loggingConfigFile = pkgs.writeTextFile {
    name = loggingConfigFilename;
    text = cfg.logging;
  };

  esPlugins = pkgs.buildEnv {
    name = "elasticsearch-plugins";
    paths = cfg.plugins;
    postBuild = "${pkgs.coreutils}/bin/mkdir -p $out/plugins";
  };

in
{

  ###### interface
  disabledModules = [ "services/search/elasticsearch.nix" ];

  options.services.elasticsearch = {
    enable = mkOption {
      description = lib.mdDoc "Whether to enable elasticsearch.";
      default = false;
      type = types.bool;
    };

    package = mkOption {
      description = lib.mdDoc "Elasticsearch package to use.";
      default = pkgs.callPackage "${self}/pkgs/elasticsearch.nix" { };
      defaultText = literalExpression "pkgs.elasticsearch";
      type = types.package;
    };

    listenAddress = mkOption {
      description = lib.mdDoc "Elasticsearch listen address.";
      default = "127.0.0.1";
      type = types.str;
    };

    port = mkOption {
      description = lib.mdDoc "Elasticsearch port to listen for HTTP traffic.";
      default = 9200;
      type = types.port;
    };

    tcp_port = mkOption {
      description = lib.mdDoc "Elasticsearch port for the node to node communication.";
      default = 9300;
      type = types.int;
    };

    cluster_name = mkOption {
      description = lib.mdDoc "Elasticsearch name that identifies your cluster for auto-discovery.";
      default = "elasticsearch";
      type = types.str;
    };

    single_node = mkOption {
      description = lib.mdDoc "Start a single-node cluster";
      default = true;
      type = types.bool;
    };

    config = mkOption {
      description = "Configuration for elasticsearch";
      inherit (yaml) type;
      default = { };
    };

    extraConf = mkOption {
      description = lib.mdDoc "Extra configuration for elasticsearch.";
      default = "";
      type = types.str;
      example = ''
        node.name: "elasticsearch"
        node.master: true
        node.data: false
      '';
    };

    logging = mkOption {
      description = lib.mdDoc "Elasticsearch logging configuration.";
      default = ''
        logger.action.name = org.elasticsearch.action
        logger.action.level = info

        appender.console.type = Console
        appender.console.name = console
        appender.console.layout.type = PatternLayout
        appender.console.layout.pattern = [%d{ISO8601}][%-5p][%-25c{1.}] %marker%m%n

        rootLogger.level = info
        rootLogger.appenderRef.console.ref = console
      '';
      type = types.str;
    };

    dataDir = mkOption {
      type = types.path;
      default = "/var/lib/elasticsearch";
      description = lib.mdDoc ''
        Data directory for elasticsearch.
      '';
    };

    extraCmdLineOptions = mkOption {
      description = lib.mdDoc "Extra command line options for the elasticsearch launcher.";
      default = [ ];
      type = types.listOf types.str;
    };

    extraJavaOptions = mkOption {
      description = lib.mdDoc "Extra command line options for Java.";
      default = [ ];
      type = types.listOf types.str;
      example = [ "-Djava.net.preferIPv4Stack=true" ];
    };

    plugins = mkOption {
      description = lib.mdDoc "Extra elasticsearch plugins";
      default = [ ];
      type = types.listOf types.package;
      example = lib.literalExpression "[ pkgs.elasticsearchPlugins.discovery-ec2 ]";
    };

    restartIfChanged = mkOption {
      type = types.bool;
      description = lib.mdDoc ''
        Automatically restart the service on config change.
        This can be set to false to defer restarts on a server or cluster.
        Please consider the security implications of inadvertently running an older version,
        and the possibility of unexpected behavior caused by inconsistent versions across a cluster when disabling this option.
      '';
      default = true;
    };

  };

  ###### implementation

  config = mkIf cfg.enable {

    services.elasticsearch.config = lib.attrsets.mapAttrsRecursive (_: value: lib.mkDefault value) {
      network.host = cfg.listenAddress;
      cluster.name = cfg.cluster_name;

      http.port = cfg.port;
      transport.port = cfg.tcp_port;

      #discovery.type = lib.mkIf cfg.single_node "single-node";
    };
    systemd.services.elasticsearch = {
      description = "Elasticsearch Daemon";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      path = [
        pkgs.inetutils
        pkgs.nushell
        cfg.package
      ];
      inherit (cfg) restartIfChanged;
      environment = {
        ES_HOME = cfg.dataDir;
        ES_JAVA_OPTS = toString cfg.extraJavaOptions;
        ES_PATH_CONF = configDir;
      };
      serviceConfig = {
        ExecStart = "${cfg.package}/bin/elasticsearch ${toString cfg.extraCmdLineOptions}";
        User = "elasticsearch";
        PermissionsStartOnly = true;
        LimitNOFILE = "1024000";
        TimeoutStartSec = "Infinity";
      };
      preStart =

        ''
          ${optionalString (!config.boot.isContainer) ''
            # Only set vm.max_map_count if lower than ES required minimum
            # This avoids conflict if configured via boot.kernel.sysctl
            if [ `${pkgs.procps}/bin/sysctl -n vm.max_map_count` -lt 262144 ]; then
              ${pkgs.procps}/bin/sysctl -w vm.max_map_count=262144
            fi
          ''}
          mkdir -m 0700 -p ${cfg.dataDir}



          # Install plugins
          ln -sfT ${esPlugins}/plugins ${cfg.dataDir}/plugins
          ln -sfT ${cfg.package}/lib ${cfg.dataDir}/lib
          ln -sfT ${cfg.package}/modules ${cfg.dataDir}/modules

          # elasticsearch needs to create the elasticsearch.keystore in the config directory
          # so this directory needs to be writable.
          mkdir -m 0700 -p ${configDir}

          # Note that we copy config files from the nix store instead of symbolically linking them
          # because otherwise X-Pack Security will raise the following exception:
          # java.security.AccessControlException:
          # access denied ("java.io.FilePermission" "/var/lib/elasticsearch/config/elasticsearch.yml" "read")

          cp ${elasticsearchYml} ${configDir}/elasticsearch.yml
          # Make sure the logging configuration for old elasticsearch versions is removed:
          rm -f "${configDir}/logging.yml"
          cp ${loggingConfigFile} ${configDir}/${loggingConfigFilename}
          mkdir -p ${configDir}/scripts
          cp ${cfg.package}/config/jvm.options ${configDir}/jvm.options
          # redirect jvm logs to the data directory
          mkdir -m 0700 -p ${cfg.dataDir}/logs
          ${pkgs.sd}/bin/sd 'logs/gc.log' '${cfg.dataDir}/logs/gc.log' ${configDir}/jvm.options \

          if [ "$(id -u)" = 0 ]; then chown -R elasticsearch:elasticsearch ${cfg.dataDir}; fi

          # required for enrolment
          touch "${configDir}/users"
          touch "${configDir}/users_roles"


        '';
      postStart =
        let
          setPasswordScript =
            pkgs.writeText "set-passwords.nu"
              #nu
              ''
                loop {
                  try {
                    http get --max-time 1sec --full --allow-errors http://localhost:9200
                  } catch {|err|
                    if $err.msg == "Network failure" {
                      sleep 1sec
                      continue
                    }
                  }
                  print "reachable!"
                  break
                }
                open /run/secrets/elk.yaml  | get "elk.users" | transpose |rename name password | each {|user|
                  let res = echo $"($user.password)\n($user.password)" | elasticsearch-reset-password -b -i -u $user.name | complete
                }
              '';
        in

        ''
          nu ${setPasswordScript}
        '';
    };

    environment.systemPackages = [ cfg.package ];

    users = {
      groups.elasticsearch.gid = config.ids.gids.elasticsearch;
      users.elasticsearch = {
        uid = config.ids.uids.elasticsearch;
        description = "Elasticsearch daemon user";
        group = "elasticsearch";
      };
    };
  };
}
