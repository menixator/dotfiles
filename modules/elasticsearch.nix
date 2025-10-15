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
      type = types.nullOr type.str;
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

    services.elasticsearch.logging =
      let
        stringifyPath = lib.strings.replaceString "/" "\${sys:file.separator}";
        var = name: "\${sys:${name}}";
        base = stringifyPath "${var "es.logs.base_path"}/${var "es.logs.cluster_name"}";
      in
      lib.attrsets.mapAttrsRecursive (_path: val: (lib.mkDefault val)) {

        status = "error";
        appender.console = {
          type = "Console";
          name = "console";
          layout = {
            type = "PatternLayout";
            pattern = "[%d{ISO8601}][%-5p][%-25c{1.}] [%node_name]%marker %m%consoleException%n";
          };
        };

        appender.rolling = {

          ######## Server JSON ############################
          type = "RollingFile";
          name = "rolling";
          fileName = base + "_server.json";
          layout = {
            type = "ECSJsonLayout";
            dataset = "elasticsearch.server";
          };

          filePattern = base + "-%d{yyyy-MM-dd}-%i.json.gz";
          policies = {
            type = "Policies";
            time = {
              type = "TimeBasedTriggeringPolicy";
              interval = "1";
              modulate = "true";
            };
            size = {
              type = "SizeBasedTriggeringPolicy";
              size = "128MB";
            };
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            fileIndex = "nomax";
            action = {
              type = "Delete";
              basepath = "\${sys:es.logs.base_path}";
              condition = {
                type = "IfFileName";
                glob = "\${sys:es.logs.cluster_name}-*";
                nested_condition.type = "IfAccumulatedFileSize";
                nested_condition.exceeds = "2GB";
              };
            };
          };
        };
        appender.rolling_old = {
          ################################################
          ######## Server -  old style pattern ###########
          type = "RollingFile";
          name = "rolling_old";
          fileName = base + ".log";
          layout.type = "PatternLayout";
          layout.pattern = "[%d{ISO8601}][%-5p][%-25c{1.}] [%node_name]%marker %m%n";

          filePattern = base + "-%d{yyyy-MM-dd}-%i.log.gz";
          policies = {
            type = "Policies";
            time.type = "TimeBasedTriggeringPolicy";
            time.interval = "1";
            time.modulate = "true";
            size.type = "SizeBasedTriggeringPolicy";
            size.size = "128MB";
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            fileIndex = "nomax";
            action = {
              type = "Delete";
              basepath = "\${sys:es.logs.base_path}";
              condition = {
                type = "IfFileName";
                glob = "\${sys:es.logs.cluster_name}-*";
                nested_condition = {
                  type = "IfAccumulatedFileSize";
                  exceeds = "2GB";
                };
              };
            };
          };
        };
        ################################################
        rootLogger = {
          level = "info";
          appenderRef = {
            console.ref = "console";
            rolling.ref = "rolling";
            rolling_old.ref = "rolling_old";
          };
        };

        ######## Deprecation JSON #######################
        appender.deprecation_rolling = {
          type = "RollingFile";
          name = "deprecation_rolling";
          fileName = base + "_deprecation.json";
          layout = {
            type = "ECSJsonLayout";
            # Intentionally follows a different pattern to above
            dataset = "elasticsearch.deprecation";
          };
          filter.rate_limit.type = "RateLimitingFilter";

          filePattern = base + "_deprecation-%i.json.gz";
          policies = {
            type = "Policies";
            size = {
              type = "SizeBasedTriggeringPolicy";
              size = "1GB";
            };
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            max = "4";
          };
        };
        appender.header_warning = {

          type = "HeaderWarningAppender";
          name = "header_warning";
        };

        ######## Search slowlog JSON ####################
        appender.index_search_slowlog_rolling = {
          type = "RollingFile";
          name = "index_search_slowlog_rolling";
          fileName = base + "_index_search_slowlog.json";
          layout = {
            type = "ECSJsonLayout";
            dataset = "elasticsearch.index_search_slowlog";
          };

          filePattern = base + "_index_search_slowlog-%i.json.gz";
          policies = {
            type = "Policies";
            size = {
              type = "SizeBasedTriggeringPolicy";
              size = "1GB";
            };
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            max = "4";
          };
        };

        ######## Indexing slowlog JSON ##################
        appender.index_indexing_slowlog_rolling = {
          type = "RollingFile";
          name = "index_indexing_slowlog_rolling";
          fileName = base + "_index_indexing_slowlog.json";
          layout = {
            type = "ECSJsonLayout";
            dataset = "elasticsearch.index_indexing_slowlog";
          };

          filePattern = base + "_index_indexing_slowlog-%i.json.gz";
          policies = {
            type = "Policies";
            size.type = "SizeBasedTriggeringPolicy";
            size.size = "1GB";
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            max = "4";
          };
        };

        ######## ES|QL query log JSON ####################
        appender.esql_querylog_rolling = {
          type = "RollingFile";
          name = "esql_querylog_rolling";
          fileName = base + "_esql_querylog.json";
          layout.type = "ECSJsonLayout";
          layout.dataset = "elasticsearch.esql_querylog";

          filePattern = base + "_esql_querylog-%i.json.gz";
          policies = {
            type = "Policies";
            size = {
              type = "SizeBasedTriggeringPolicy";
              size = "1GB";
            };
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            max = "4";
          };
        };

        appender.audit_rolling = {

          # "node.name" node name from the `elasticsearch.yml` settings
          # "node.id" node id which should not change between cluster restarts
          # "host.name" unresolved hostname of the local node
          # "host.ip" the local bound ip (i.e. the ip listening for connections)
          # "origin.type" a received REST request is translated into one or more transport requests. This indicates which processing layer generated the event "rest" or "transport" (internal)
          # "event.action" the name of the audited event, eg. "authentication_failed", "access_granted", "run_as_granted", etc.
          # "authentication.type" one of "realm", "api_key", "token", "anonymous" or "internal"
          # "user.name" the subject name as authenticated by a realm
          # "user.run_by.name" the original authenticated subject name that is impersonating another one.
          # "user.run_as.name" if this "event.action" is of a run_as type, this is the subject name to be impersonated as.
          # "user.realm" the name of the realm that authenticated "user.name"
          # "user.realm_domain" if "user.realm" is under a domain, this is the name of the domain
          # "user.run_by.realm" the realm name of the impersonating subject ("user.run_by.name")
          # "user.run_by.realm_domain" if "user.run_by.realm" is under a domain, this is the name of the domain
          # "user.run_as.realm" if this "event.action" is of a run_as type, this is the realm name the impersonated user is looked up from
          # "user.run_as.realm_domain" if "user.run_as.realm" is under a domain, this is the name of the domain
          # "user.roles" the roles array of the user; these are the roles that are granting privileges
          # "apikey.id" this field is present if and only if the "authentication.type" is "api_key"
          # "apikey.name" this field is present if and only if the "authentication.type" is "api_key"
          # "authentication.token.name" this field is present if and only if the authenticating credential is a service account token
          # "authentication.token.type" this field is present if and only if the authenticating credential is a service account token
          # "cross_cluster_access" this field is present if and only if the associated authentication occurred cross cluster
          # "event.type" informs about what internal system generated the event; possible values are "rest", "transport", "ip_filter" and "security_config_change"
          # "origin.address" the remote address and port of the first network hop, i.e. a REST proxy or another cluster node
          # "realm" name of a realm that has generated an "authentication_failed" or an "authentication_successful"; the subject is not yet authenticated
          # "realm_domain" if "realm" is under a domain, this is the name of the domain
          # "url.path" the URI component between the port and the query string; it is percent (URL) encoded
          # "url.query" the URI component after the path and before the fragment; it is percent (URL) encoded
          # "request.method" the method of the HTTP request, i.e. one of GET, POST, PUT, DELETE, OPTIONS, HEAD, PATCH, TRACE, CONNECT
          # "request.body" the content of the request body entity, JSON escaped
          # "request.id" a synthetic identifier for the incoming request, this is unique per incoming request, and consistent across all audit events generated by that request
          # "action" an action is the most granular operation that is authorized and this identifies it in a namespaced way (internal)
          # "request.name" if the event is in connection to a transport message this is the name of the request class, similar to how rest requests are identified by the url path (internal)
          # "indices" the array of indices that the "action" is acting upon
          # "opaque_id" opaque value conveyed by the "X-Opaque-Id" request header
          # "trace_id" an identifier conveyed by the part of "traceparent" request header
          # "x_forwarded_for" the addresses from the "X-Forwarded-For" request header, as a verbatim string value (not an array)
          # "transport.profile" name of the transport profile in case this is a "connection_granted" or "connection_denied" event
          # "rule" name of the applied rule if the "origin.type" is "ip_filter"
          # the "put", "delete", "change", "create", "invalidate" fields are only present
          # when the "event.type" is "security_config_change" and contain the security config change (as an object) taking effect
          layout.pattern = lib.strings.concatStringsSep "" (
            builtins.map lib.strings.trim (
              lib.strings.splitString "\n" ''
                {
                  "type":"audit", 
                  "timestamp":"%d{yyyy-MM-dd'T'HH:mm:ss,SSSZ}"
                  %varsNotEmpty{, "cluster.name":"%enc{%map{cluster.name}}{JSON}"}
                  %varsNotEmpty{, "cluster.uuid":"%enc{%map{cluster.uuid}}{JSON}"}
                  %varsNotEmpty{, "node.name":"%enc{%map{node.name}}{JSON}"}
                  %varsNotEmpty{, "node.id":"%enc{%map{node.id}}{JSON}"}
                  %varsNotEmpty{, "host.name":"%enc{%map{host.name}}{JSON}"}
                  %varsNotEmpty{, "host.ip":"%enc{%map{host.ip}}{JSON}"}
                  %varsNotEmpty{, "event.type":"%enc{%map{event.type}}{JSON}"}
                  %varsNotEmpty{, "event.action":"%enc{%map{event.action}}{JSON}"}
                  %varsNotEmpty{, "authentication.type":"%enc{%map{authentication.type}}{JSON}"}
                  %varsNotEmpty{, "user.name":"%enc{%map{user.name}}{JSON}"}
                  %varsNotEmpty{, "user.run_by.name":"%enc{%map{user.run_by.name}}{JSON}"}
                  %varsNotEmpty{, "user.run_as.name":"%enc{%map{user.run_as.name}}{JSON}"}
                  %varsNotEmpty{, "user.realm":"%enc{%map{user.realm}}{JSON}"}
                  %varsNotEmpty{, "user.realm_domain":"%enc{%map{user.realm_domain}}{JSON}"}
                  %varsNotEmpty{, "user.run_by.realm":"%enc{%map{user.run_by.realm}}{JSON}"}
                  %varsNotEmpty{, "user.run_by.realm_domain":"%enc{%map{user.run_by.realm_domain}}{JSON}"}
                  %varsNotEmpty{, "user.run_as.realm":"%enc{%map{user.run_as.realm}}{JSON}"}
                  %varsNotEmpty{, "user.run_as.realm_domain":"%enc{%map{user.run_as.realm_domain}}{JSON}"}
                  %varsNotEmpty{, "user.roles":%map{user.roles}}
                  %varsNotEmpty{, "apikey.id":"%enc{%map{apikey.id}}{JSON}"}
                  %varsNotEmpty{, "apikey.name":"%enc{%map{apikey.name}}{JSON}"}
                  %varsNotEmpty{, "authentication.token.name":"%enc{%map{authentication.token.name}}{JSON}"}
                  %varsNotEmpty{, "authentication.token.type":"%enc{%map{authentication.token.type}}{JSON}"}
                  %varsNotEmpty{, "cross_cluster_access":%map{cross_cluster_access}}
                  %varsNotEmpty{, "origin.type":"%enc{%map{origin.type}}{JSON}"}
                  %varsNotEmpty{, "origin.address":"%enc{%map{origin.address}}{JSON}"}
                  %varsNotEmpty{, "realm":"%enc{%map{realm}}{JSON}"}
                  %varsNotEmpty{, "realm_domain":"%enc{%map{realm_domain}}{JSON}"}
                  %varsNotEmpty{, "url.path":"%enc{%map{url.path}}{JSON}"}
                  %varsNotEmpty{, "url.query":"%enc{%map{url.query}}{JSON}"}
                  %varsNotEmpty{, "request.method":"%enc{%map{request.method}}{JSON}"}
                  %varsNotEmpty{, "request.body":"%enc{%map{request.body}}{JSON}"}
                  %varsNotEmpty{, "request.id":"%enc{%map{request.id}}{JSON}"}
                  %varsNotEmpty{, "action":"%enc{%map{action}}{JSON}"}
                  %varsNotEmpty{, "request.name":"%enc{%map{request.name}}{JSON}"}
                  %varsNotEmpty{, "indices":%map{indices}}
                  %varsNotEmpty{, "opaque_id":"%enc{%map{opaque_id}}{JSON}"}
                  %varsNotEmpty{, "trace.id":"%enc{%map{trace.id}}{JSON}"}
                  %varsNotEmpty{, "x_forwarded_for":"%enc{%map{x_forwarded_for}}{JSON}"}
                  %varsNotEmpty{, "transport.profile":"%enc{%map{transport.profile}}{JSON}"}
                  %varsNotEmpty{, "rule":"%enc{%map{rule}}{JSON}"}
                  %varsNotEmpty{, "put":%map{put}}
                  %varsNotEmpty{, "delete":%map{delete}}
                  %varsNotEmpty{, "change":%map{change}}
                  %varsNotEmpty{, "create":%map{create}}
                  %varsNotEmpty{, "invalidate":%map{invalidate}}
                }%n''
            )
          );
          type = "RollingFile";
          name = "audit_rolling";
          fileName = base + "_audit.json";
          layout.type = "PatternLayout";

          filePattern = base + "_audit-%d{yyyy-MM-dd}-%i.json.gz";
          policies = {
            type = "Policies";
            time = {
              type = "TimeBasedTriggeringPolicy";
              interval = "1";
              modulate = "true";
            };
            size = {
              type = "SizeBasedTriggeringPolicy";
              size = "1GB";
            };
          };
          strategy = {
            type = "DefaultRolloverStrategy";
            fileIndex = "nomax";
          };
        };

        logger = {
          #################################################

          deprecation = {
            name = "org.elasticsearch.deprecation";
            level = "WARN";
            appenderRef = {
              deprecation_rolling.ref = "deprecation_rolling";
              header_warning.ref = "header_warning";
            };
            additivity = "false";
          };
          #################################################

          #################################################
          index_search_slowlog_rolling = {
            name = "index.search.slowlog";
            level = "trace";
            appenderRef.index_search_slowlog_rolling.ref = "index_search_slowlog_rolling";
            additivity = "false";
          };
          #################################################
          index_indexing_slowlog = {

            name = "index.indexing.slowlog.index";
            level = "trace";
            appenderRef.index_indexing_slowlog_rolling.ref = "index_indexing_slowlog_rolling";
            additivity = "false";
          };

          #################################################
          esql_querylog_rolling = {
            name = "esql.querylog";
            level = "trace";
            appenderRef.esql_querylog_rolling.ref = "esql_querylog_rolling";
            additivity = "false";
          };

          org_apache_pdfbox = {
            name = "org.apache.pdfbox";
            level = "off";
          };

          org_apache_poi = {
            name = "org.apache.poi";
            level = "off";
          };

          org_apache_fontbox = {
            name = "org.apache.fontbox";
            level = "off";
          };

          org_apache_xmlbeans = {
            name = "org.apache.xmlbeans";
            level = "off";
          };

          entitlements_ingest_attachment = {
            name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.ingest-attachment.ALL-UNNAMED";
            level = "error";
          };

          entitlements_repository_gcs = {
            name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.repository-gcs.ALL-UNNAMED";
            level = "error";
          };

          com_amazonaws = {
            name = "com.amazonaws";
            level = "warn";
          };

          com_amazonaws_jmx_SdkMBeanRegistrySupport = {
            name = "com.amazonaws.jmx.SdkMBeanRegistrySupport";
            level = "error";
          };

          com_amazonaws_metrics_AwsSdkMetrics = {
            name = "com.amazonaws.metrics.AwsSdkMetrics";
            level = "error";
          };

          com_amazonaws_auth_profile_internal_BasicProfileConfigFileLoader = {
            name = "com.amazonaws.auth.profile.internal.BasicProfileConfigFileLoader";
            level = "error";
          };

          com_amazonaws_services_s3_internal_UseArnRegionResolver = {

            name = "com.amazonaws.services.s3.internal.UseArnRegionResolver";
            level = "error";
          };

          entitlements_repository_s3 = {
            name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.repository-s3.ALL-UNNAMED";
            level = "error";
          };

          xpack_security_audit_logfile = {
            name = "org.elasticsearch.xpack.security.audit.logfile.LoggingAuditTrail";
            level = "info";
            appenderRef.audit_rolling.ref = "audit_rolling";
            additivity = "false";
          };

          xmlsig = {

            name = "org.apache.xml.security.signature.XMLSignature";
            level = "error";
          };

          samlxml_decrypt = {
            name = "org.opensaml.xmlsec.encryption.support.Decrypter";
            level = "fatal";
          };

          saml2_decrypt = {
            name = "org.opensaml.saml.saml2.encryption.Decrypter";
            level = "fatal";
          };

          entitlements_xpack_security = {
            name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.x-pack-security.org.elasticsearch.security";
            level = "error";
          };

          entitlements_inference = {
            name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.x-pack-inference.software.amazon.awssdk.profiles";
            level = "error";
          };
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

                let auth = open {cfg.auth.passwordsFile}  | transpose | rename name password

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
