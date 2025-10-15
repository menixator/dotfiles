{
  config,
  lib,
  pkgs,
  self,
  kit,
  ...
}:

with lib;

let
  cfg = config.services.elasticsearch;
  yaml = pkgs.formats.yaml { };

  javaProperties = kit.formats.javaProperties { };

  configurationFile = yaml.generate "elasticsearch.yml" cfg.config;
  loggingConfigFilename = "log4j2.properties";
  loggingConfigFile = javaProperties.generate loggingConfigFilename cfg.logging;

  mkDisallowedOptionModule =
    optionName: justification:
    { options, ... }:
    {
      options = setAttrByPath optionName (mkOption {
        visible = false;
        apply = _x: throw "Setting the option `${showOption optionName}' is disallowed. ${justification}";
      });
    };

  # deadnix: skip
  esPlugins = pkgs.buildEnv {
    name = "elasticsearch-plugins";
    paths = cfg.plugins;
    postBuild = "${pkgs.coreutils}/bin/mkdir -p $out/plugins";
  };

  # TODO: merge this with elastic's package

  policyToBase64 =
    module: policy:
    let
      yaml = pkgs.formats.yaml { };
      fullPolicy = {
        versions = [ cfg.package.version ];
        inherit policy;
      };

      policyPatch = pkgs.runCommand "elasticsearch-${module}-policy-patch.options" { } ''
        cat "${yaml.generate "elasticsearch-${module}-policy-patch.yaml" fullPolicy}" | ${pkgs.coreutils}/bin/base64 -w0 > $out
      '';
    in
    builtins.readFile policyPatch;

  policyOverridesFile =
    let
      options = lib.attrsets.mapAttrsToList (
        module: policy: "-Des.entitlements.policy.${module}=${policyToBase64 module policy}"
      ) cfg.entitlementPolicies;

    in
    pkgs.writeText "overide.options" (lib.strings.concatStringsSep "\n" options)

  ;

in
{

  ###### interface
  disabledModules = [ "services/search/elasticsearch.nix" ];
  imports = [ ./logging.nix ];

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

    entitlementPolicies = mkOption {
      type = lib.types.submodule {
        freeformType = with lib.types; attrsOf (attrsOf (listOf (attrsOf yaml.type)));
      };
      description = "Extra entitlementPolicies";
      default = { };
    };

    auth.passwordsFile = mkOption {
      description = ''
        Load passwords from a file. Expects the root value to be an object with keys of usernames mapped to passwords.
        Can be either yaml or json. YAML parsing will be tried first. If it fails, json will be tried. The extension of the file will be respected.
      '';
      type = types.nullOr types.str;
      default = null;
    };

    auth.enabledReservedUsers = mkOption {
      description = "List of reserved users to enable. Passwords are expected to be in services.elasticsearch.auth.passwordsFile";
      type = types.listOf (
        types.oneOf [
          "apm_system"
          "kibana_system"
          "logstash_system"
          "beats_system"
          "remote_monitoring_user"
          "elastic"
          "kibana"
        ]
      );
      default = [ ];
    };

    auth.roles = mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            propertiesFile = mkOption {
              description = "Load properties from a file. Can be either yaml or json. YAML parsing will be tried first. If it fails, json will be tried. The extension will be respected.";
              type = types.nullOr type.str;
              default = null;
            };

            properties = mkOption {
              description = ''
                Role properties. If both the file and the descriptor are provided, the properties will be deep merged into the values in the file.
              '';
              type = lib.types.submodule {
                freeformType = with lib.types; attrsOf yaml.type;
              };
              default = { };
            };
          };
        }
      );
      default = { };
    };

    auth.users = mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            propertiesFile = mkOption {
              description = "Load properties from a file. Can be either yaml or json. YAML parsing will be tried first. If it fails, json will be tried. The extension will be respected.";
              type = types.nullOr types.str;
              default = null;
            };

            passwordFile = mkOption {
              description = "Load password from a file";
              type = types.nullOr types.str;
              default = null;
            };

            properties = mkOption {
              description = "User properties. If both the file and the descriptor are provided, the descriptor will override the config in the files";
              type = lib.types.submoduleWith {
                modules =

                  [
                    {
                      freeformType = with lib.types; attrsOf yaml.type;
                    }

                    (mkDisallowedOptionModule [ "password" ] ''
                      Setting the password in nix config will move it to the nix store and is therefore unsafe.
                      Use one of the alternatives: services.auth.users.<name>.{file, passwordFile, passwordEnv}
                    '')
                  ];
              };

              default = { };
            };
          };
        }
      );
      default = { };
    };

    paths = mkOption {
      description = "Path related options for elasticsearch";

      type = lib.types.submodule {
        options = {
          home = mkOption {
            description = "ES_HOME";
            default = builtins.toString cfg.package;
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };

          data = mkOption {
            description = "path.data in elasticsearch.yaml";
            default = "/var/lib/elasticsearch";
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };

          logs = mkOption {
            description = "path.logs in elasticsearch.yaml";
            default = "/var/log/elasticsearch";
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };

          config = mkOption {
            description = "ES_PATH_CONF";
            default = "/etc/elasticsearch";
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };
        };

      };
      default = { };
    };

    acme.http = mkOption {
      type = lib.types.submodule {
        options = {
          enable = mkEnableOption "Use security.acme generated certs for transport";
          name = mkOption {
            description = "hostname";
            type = types.str;
          };
        };
      };
      default = { };
    };

    acme.transport = mkOption {
      type = lib.types.submodule {
        options = {
          enable = mkEnableOption "Use security.acme generated certs for transport";
          name = mkOption {
            description = "hostname";
            type = types.str;
          };
        };
      };
      default = { };
    };

    config = mkOption {
      description = "Configuration for elasticsearch";

      type = lib.types.submodule (
        { name, ... }:
        {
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

            path.logs = mkOption {
              visible = false;
              default = cfg.paths.logs;
              readOnly = true;
            };

            path.data = mkOption {
              visible = false;
              default = cfg.paths.data;
              readOnly = true;
            };
          };
        }
      );
      default = { };
    };

    logging = mkOption {
      description = "Elasticsearch logging configuration";

      type = lib.types.submodule {
        freeformType = javaProperties.type;
        options = {
        };
      };
      default = { };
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

      {
        assertion =
          lib.attrsets.attrByPath [ "xpack" "security" "http" "ssl" "enabled" ] false cfg.config
          -> lib.attrsets.hasAttrByPath [ "http" "publish_host" ] cfg.config;
        message = ''
          Turning on `services.elasticsearch.config.xpack.security.http.ssl.enabled` requires `http.publish_host` to be defined and resolvable.
        '';
      }
    ];

    services.elasticsearch.entitlementPolicies =

      let
        certPaths = lib.lists.unique (
          (lib.optional cfg.acme.http.enable config.security.acme.certs."${cfg.acme.http.name}".directory)
          ++ (lib.optional cfg.acme.transport.enable
            config.security.acme.certs."${cfg.acme.transport.name}".directory
          )
        );

        policy = builtins.map (path: {
          inherit path;
          mode = "read";
        }) certPaths;
      in
      lib.mkIf (cfg.acme.http.enable || cfg.acme.transport.enable) {
        x-pack-core = {
          "org.elasticsearch.sslconfig" =

            [
              {
                files = policy;
              }
            ];
        };

        server = {
          "org.elasticsearch.server" = [
            {
              files = policy;
            }
          ];
        };
      };
    services.elasticsearch.config = {

      discovery.type = lib.mkIf cfg.single_node (lib.mkDefault "single-node");

      # enable ssl for http port
      xpack.security.http.ssl =
        let
          certs = config.security.acme.certs."${cfg.acme.http.name}".directory;
        in

        lib.mkIf cfg.acme.http.enable

          {
            enabled = true;
            certificate = "${certs}/fullchain.pem";
            key = "${certs}/key.pem";
            certificate_authorities = "${certs}/chain.pem";
          };

      # enable ssl for transport port
      xpack.security.transport.ssl =

        let
          certs = config.security.acme.certs."${cfg.acme.transport.name}".directory;
        in
        {
          enabled = true;
          certificate = "${certs}/fullchain.pem";
          key = "${certs}/key.pem";
          certificate_authorities = "${certs}/chain.pem";
          verification_mode = "certificate";
        };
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

      environment = {
        ES_HOME = cfg.paths.home;
        ES_JAVA_OPTS = lib.strings.escapeShellArgs cfg.extraJavaOptions;
        ES_PATH_CONF = cfg.paths.config;
      };

      script =
        let
          setPasswordScript =
            pkgs.writeText "set-passwords.nu"
              #nu
              ''
                let config = open ${configurationFile}
                # when ssl is enabled, this property should be true
                let use_https = ($config | get xpack?.security?.http?.ssl?.enabled? | default false)
                let https_host = ($config | get http?.publish_host | default null)
                if $https_host == null {
                  print "if `xpack.security.http.ssl.enabled` is `true`, an `http.publish_host` is required to configure users"
                  exit 1
                }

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
                      print checking $url
                      let res = http get --insecure --max-time 1sec --full --allow-errors $url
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
                  # If its a non-zero exit code, that means the cgroup does not exist. (The service is down)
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
                      # map ipv4-mapped-ipv6 addresses back into ipv4
                      | update ip {|row|
                        $row.ip | parse "[::ffff:{host}]" | get 0?.host? | default $row.ip
                      }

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
                    | upsert host { |addr| $"(if $proto == "https" { $https_host } else { $addr.ip }):($addr.port)" } 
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
                let url = $"($proto)://($final_candidate)"

                print $"final url: ($url)"

                let auth = open "${cfg.auth.passwordsFile}"  | transpose | rename name password

                $auth | each {|user|
                  let res = echo $"($user.password)\n($user.password)" | elasticsearch-reset-password -b -i -u $user.name --url $url | complete
                  
                  if $res.exit_code == 0 {
                    print $"updated the password of '($user.name)' successfully"
                  } else {
                    print $"failed to update the password of '($user.name)'"
                    print $res
                  }
                }
              '';
        in

        #bash
        ''
          nu ${setPasswordScript}
        '';
    };

    # Based on the default elasticsearch  distribution service
    # https://github.com/elastic/elasticsearch/blob/f1045edc430a85508d8eeb633e6e76b0254ae41a/distribution/packages/src/common/systemd/elasticsearch.service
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
      restartIfChanged = true;
      environment = {
        ES_HOME = cfg.paths.home;
        ES_JAVA_OPTS = lib.strings.escapeShellArgs cfg.extraJavaOptions;
        ES_PATH_CONF = cfg.paths.config;
      };
      serviceConfig = {
        ExecStart = "${cfg.package}/bin/elasticsearch ${toString cfg.extraCmdLineOptions}";
        User = "elasticsearch";
        StateDirectory = "elasticsearch";

        # StandardOutput is configured to redirect to journalctl since
        # some error messages may be logged in standard output before
        # elasticsearch logging system is initialized. Elasticsearch
        # stores its logs in /var/log/elasticsearch and does not use
        # journalctl by default. If you also want to enable journalctl
        # logging, you can simply remove the "quiet" option from ExecStart.
        StandardOutput = "journal";
        StandardError = "inherit";

        # Specifies the maximum file descriptor number that can be opened by this process
        LimitNOFILE = 65535;

        # Specifies the maximum number of processes
        LimitNPROC = 4096;

        # Specifies the maximum size of virtual memory
        LimitAS = "infinity";

        # Specifies the maximum file size
        LimitFSIZE = "infinity";

        # Disable timeout logic and wait until process is stopped
        TimeoutStopSec = 0;

        # SIGTERM signal is used to stop the Java process
        KillSignal = "SIGTERM";

        # Send the signal only to the JVM rather than its control group
        KillMode = "process";

        # Java process is never killed
        SendSIGKILL = "no";

        # When a JVM receives a SIGTERM signal it exits with code 143
        SuccessExitStatus = 143;

        # Allow a slow startup before the systemd notifier module kicks in to extend the timeout
        TimeoutStartSec = 900;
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
        '';
    };

    systemd.tmpfiles.settings.elasticsearch = {
      "${cfg.paths.logs}".d = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "2750";
      };

      "${cfg.paths.config}".d = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "2750";
      };

      "${cfg.paths.config}/scripts".d = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "0750";
      };

      "${cfg.paths.config}/jvm.options.d".d = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "0750";
      };

      "${cfg.paths.config}/jvm.options"."L+" = {
        argument = "${cfg.package}/config/jvm.options";
      };

      "${cfg.paths.config}/elasticsearch.yml"."L+" = {
        argument = builtins.toString configurationFile;
      };

      "${cfg.paths.config}/jvm.options.d/99-server-policy-patch.options"."L+" = {
        argument = builtins.toString policyOverridesFile;
      };

      "${cfg.paths.config}/log4j2.properties"."L+" = {
        argument = builtins.toString loggingConfigFile;
      };

      "${cfg.paths.config}/users".f = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "0640";
      };

      "${cfg.paths.config}/users_roles".f = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "0640";
      };

      "${cfg.paths.data}".d = {
        group = "elasticsearch";
        user = "elasticsearch";
        mode = "0750";
      };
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
