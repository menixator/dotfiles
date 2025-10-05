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

  configurationFile = yaml.generate "elasticsearch.yml" cfg.config;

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
      description = "Whether to enable elasticsearch.";
      default = false;
      type = types.bool;
    };

    package = mkOption {
      description = "Elasticsearch package to use.";
      default = pkgs.callPackage "${self}/pkgs/elasticsearch.nix" { };
      defaultText = literalExpression "pkgs.elasticsearch";
      type = types.package;
    };

    single_node = mkOption {
      description = "Start a single-node cluster";
      default = true;
      type = types.bool;
    };

    config = mkOption {
      description = "Configuration for elasticsearch";

      type = lib.types.submodule {
        freeformType = yaml.type;

        options = {

          cluster.name = mkOption {
            description = "Elasticsearch name that identifies your cluster for auto-discovery.";
            default = "elasticsearch";
            type = types.str;
          };

          network.host = mkOption {
            description = "Elasticsearch listen address.";
            default = "127.0.0.1";
            type = types.str;
          };

          transport.port = mkOption {
            description = "Elasticsearch port for the node to node communication. Can be a range";
            default = 9300;
            type = types.either types.port types.str;
          };

          http.port = mkOption {
            description = "Elasticsearch port to listen for HTTP traffic.";
            default = 9200;
            type = types.either types.port types.str;
          };

        };
      };
      default = { };
    };

    logging = mkOption {
      description = "Elasticsearch logging configuration.";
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
      description = ''
        Data directory for elasticsearch.
      '';
    };

    extraCmdLineOptions = mkOption {
      description = "Extra command line options for the elasticsearch launcher.";
      default = [ ];
      type = types.listOf types.str;
    };

    extraJavaOptions = mkOption {
      description = "Extra command line options for Java.";
      default = [ ];
      type = types.listOf types.str;
      example = [ "-Djava.net.preferIPv4Stack=true" ];
    };

    plugins = mkOption {
      description = "Extra elasticsearch plugins";
      default = [ ];
      type = types.listOf types.package;
      example = lib.literalExpression "[ pkgs.elasticsearchPlugins.discovery-ec2 ]";
    };

    restartIfChanged = mkOption {
      type = types.bool;
      description = ''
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
    assertions = [

      (

        let
          mapCountLimit = builtins.toString config.boot.kernel.sysctl."vm.max_map_count";
        in
        {
          assertion =
            (!config.boot.isContainer && config.boot.kernel.sysctl ? "vm.max_map_count")
            -> (lib.toIntBase10 mapCountLimit) > 262144;
          message = ''
            Elasticsearch uses a mmapfs directory by default to store its indices. The configured system limit(${mapCountLimit}) on mmap counts is too low, which may result in out of memory exceptions. See https://www.elastic.co/docs/deploy-manage/deploy/self-managed/vm-max-map-count for details.
          '';
        }
      )
    ];

    services.elasticsearch.config = {
      discovery.type = lib.mkIf cfg.single_node (lib.mkDefault "single-node");
    };

    systemd.targets.elasticsearch = {
      description = "Elasticsearch";
      requires = [
        "elasticsearch.service"
        "elasticsearch-user-sync.service"
      ];
      after = [
        "elasticsearch.service"
        "elasticsearch-user-sync.service"
      ];
      upheldBy = [
        "elasticsearch.service"
        "elasticsearch-user-sync.service"
      ];
    };

    systemd.services.elasticsearch-user-sync = {
      description = "Syncs elasticsearch users";
      requires = [ "elasticsearch.service" ];
      after = [
        "network.target"
        "elasticsearch.service"
      ];
      wantedBy = [ "multi-user.target" ];
      path = [
        pkgs.nushell
        pkgs.iproute2
        cfg.package
      ];
      script =
        let
          setPasswordScript =
            pkgs.writeText "set-passwords.nu"
              #nu
              ''
                let config = open ${configurationFile}
                # when ssl is enabled, this property should be true
                let use_https = ($config | get xpack?.security?.http?.ssl?.enabled? | default false)
                let proto = if $use_https { "https" } else { "http" }

                # find the host that elastic is listening at
                # defaulting to other config keys that can also set it
                let http_host = ($config | get http?.bind_host?) |  default ($config | get http?.host?) | default ($config | get network?.bind_host?) | default ($config | get network?.host?) | default null
                # find http port. Defaulting to 9200-9300 which is elastic's default
                let http_port = ($config | get http?.port?) | default "9200-9300"         

                # parsing the port/port-range
                let port_parse_result = $http_port | into string | parse --regex r#'^(?<port>\d+)$|^(?<start>\d+)\s*-\s*(?<end>\d+)$'# | get 0? | default null;

                if $port_parse_result == null {
                  print "invalid http port"
                  exit 1
                }

                # convert it to an object
                let final_http_port = do {
                  if ($port_parse_result.port | is-empty) {
                    $port_parse_result | reject port | merge { type: "port-range" }
                  } else {
                    $port_parse_result | reject start end | merge { type: "port" }
                  }
                }

                # a function to check if a given url is hosting an elastic instance
                def is-elasticsearch [url:string] { 
                    try {
                      let res = http get --max-time 1sec --full --allow-errors $url
                      # if its a successful request and 401 is returned, its likely elastic
                      if $res.status == 401 { "yes" } else { "no" }
                    } catch {|err|
                      match $err.msg {
                        "Network failure" => { "maybe"} 
                        # I/O errors will be thrown on elastic's transport port
                        "I/O error" => { "no"} 
                      }
                    }
                }

                mut final_candidate = null
                mut rejected = []
                loop {
                  # Get a filtered ss list
                  let res = echo "cgroup = /system.slice/elasticsearch.service" | ss -tln -F- | complete
                  # If its a non-zero request, that means the cgroup does not exist. (The service is down)
                  if $res.exit_code != 0 {
                    print "could not find cgroup: '/system.slice/elasticsearch.service'"
                    exit 1
                  }
                  # parse ss output
                  let ports = $res.stdout 
                      | from ssv --minimum-spaces 1  
                      | rename state rx-q tx-q local peer 
                      | select local 
                      | each {
                        $in.local | parse --regex "^(?<ip>.+):(?<port>.+)$" 
                      } 
                      | each { into record }

                  # filter the addresses it could potentially be.
                  let candidate_addrs = $ports | filter {|addr|
                    let port = $addr.port
                    if $final_http_port.type == "port" and $final_http_port.port == $port {
                      return true
                    } else if $final_http_port.type == "port-range" and $port >= $final_http_port.start  and $port < $final_http_port.end {
                      return true
                    }
                    return false
                  }
                  # cloning this mutable variable because you cannot use mutable variables in closures in nu
                  let rejected_clone = $rejected

                  # check if any of the listening ports are http
                  let results = $candidate_addrs 
                    | upsert host { |addr| $"($addr.ip):($addr.port)" } 
                    # do not try an already rejected option
                    | filter {|candidate| not ( $candidate.host in $rejected_clone )} 
                    | upsert is-elasticsearch {|candidate|
                      is-elasticsearch $"($proto)://($candidate.host)"
                    }

                  # get the first candidate
                  let potential_candidate = $results | where is-elasticsearch == "yes" | get 0?.host? | default null

                  # break out of loop if there was a candidate
                  if $potential_candidate != null {
                    $final_candidate = $potential_candidate
                    break
                  }
                  # update rejected
                  $rejected = $rejected ++ ($results | where is-elasticsearch == "no" | get host)
                  sleep 1sec
                }
                print $"final candidate: ($proto)://($final_candidate)"
                open /run/secrets/elk.yaml  | get "elk.users" | transpose |rename name password | each {|user|
                  let res = echo $"($user.password)\n($user.password)" | elasticsearch-reset-password -b -i -u $user.name | complete
                }
              '';
        in

        #bash
        ''
          nu ${setPasswordScript}
        '';
    };

    systemd.services.elasticsearch = {
      description = "Elasticsearch Daemon";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      path = [
        # TODO: necessary?
        pkgs.inetutils
        pkgs.procps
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
          ${optionalString (!config.boot.isContainer)
            #bash
            ''
              # Only set vm.max_map_count if lower than ES required minimum
              # This avoids conflict if configured via boot.kernel.sysctl
              max_map_count=$(sysctl -n vm.max_map_count)
              if [ $max_map_count -lt 262144 ]; then
                # TODO: change this to a proper multi-line and maybe output this to stderr
                echo Elasticsearch uses a mmapfs directory by default to store its indices. The configured system limit\($max_map_count\) on mmap counts is too low, which may result in out of memory exceptions. See https://www.elastic.co/docs/deploy-manage/deploy/self-managed/vm-max-map-count for details.
                echo Refusing to start on the account of low mmap counts.
                exit 1
              fi
            ''
          }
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

          cp ${configurationFile} ${configDir}/elasticsearch.yml
          # Make sure the logging configuration for old elasticsearch versions is removed:
          rm -f "${configDir}/logging.yml"
          cp ${loggingConfigFile} ${configDir}/${loggingConfigFilename}
          mkdir -p ${configDir}/scripts
          cp ${cfg.package}/config/jvm.options ${configDir}/jvm.options
          # redirect jvm logs to the data directory
          mkdir -m 0700 -p ${cfg.dataDir}/logs

          # required for enrolment
          touch "${configDir}/users"
          touch "${configDir}/users_roles"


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
