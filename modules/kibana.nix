{
  config,
  lib,
  options,
  pkgs,
  self,
  ...
}:

with lib;

let
  cfg = config.services.kibana;
  opt = options.services.kibana;

  cfgFile = pkgs.writeText "kibana.json" (
    builtins.toJSON (
      filterAttrsRecursive (_n: v: v != null && v != [ ]) (
        {
          server.host = cfg.listenAddress;
          server.port = cfg.port;
          server.ssl.certificate = cfg.cert;
          server.ssl.key = cfg.key;

          elasticsearch.url = cfg.elasticsearch.url;
          elasticsearch.hosts = cfg.elasticsearch.hosts;
          elasticsearch.username = cfg.elasticsearch.username;
          elasticsearch.password = cfg.elasticsearch.password;

          elasticsearch.ssl.certificate = cfg.elasticsearch.cert;
          elasticsearch.ssl.key = cfg.elasticsearch.key;
          elasticsearch.ssl.certificateAuthorities = cfg.elasticsearch.certificateAuthorities;
        }
        // cfg.config
      )
    )
  );

in
{
  options.services.kibana = {
    enable = mkEnableOption "kibana service";

    listenAddress = mkOption {
      description = "Kibana listening host";
      default = "127.0.0.1";
      type = types.str;
    };

    port = mkOption {
      description = "Kibana listening port";
      default = 5601;
      type = types.port;
    };

    cert = mkOption {
      description = "Kibana ssl certificate.";
      default = null;
      type = types.nullOr types.path;
    };

    key = mkOption {
      description = "Kibana ssl key.";
      default = null;
      type = types.nullOr types.path;
    };

    elasticsearch = {
      local = mkOption {
        description = ''
          Whether the elasticsearch is a local instance. This would make kibana wait till the elasticsearch.target has been reached
        '';
        type = types.bool;
      };

      url = mkOption {
        description = ''
          Elasticsearch url.

          Defaults to `"http://localhost:9200"`.

          Don't set this when using Kibana >= 7.0.0 because it will result in a
          configuration error. Use {option}`services.kibana.elasticsearch.hosts`
          instead.
        '';
        default = null;
        type = types.nullOr types.str;
      };

      hosts = mkOption {
        description = ''
          The URLs of the Elasticsearch instances to use for all your queries.
          All nodes listed here must be on the same cluster.

          Defaults to `[ "http://localhost:9200" ]`.

          This option is only valid when using kibana >= 6.6.
        '';
        default = null;
        type = types.nullOr (types.listOf types.str);
      };

      username = mkOption {
        description = "Username for elasticsearch basic auth.";
        default = null;
        type = types.nullOr types.str;
      };

      password = mkOption {
        description = "Password for elasticsearch basic auth.";
        default = null;
        type = types.nullOr types.str;
      };

      ca = mkOption {
        description = ''
          CA file to auth against elasticsearch.

          It's recommended to use the {option}`certificateAuthorities` option
          when using kibana-5.4 or newer.
        '';
        default = null;
        type = types.nullOr types.path;
      };

      certificateAuthorities = mkOption {
        description = ''
          CA files to auth against elasticsearch.

          Please use the {option}`ca` option when using kibana \< 5.4
          because those old versions don't support setting multiple CA's.

          This defaults to the singleton list [ca] when the {option}`ca` option is defined.
        '';
        default = if cfg.elasticsearch.ca == null then [ ] else [ ca ];
        defaultText = literalExpression ''
          if config.${opt.elasticsearch.ca} == null then [ ] else [ ca ]
        '';
        type = types.listOf types.path;
      };

      cert = mkOption {
        description = "Certificate file to auth against elasticsearch.";
        default = null;
        type = types.nullOr types.path;
      };

      key = mkOption {
        description = "Key file to auth against elasticsearch.";
        default = null;
        type = types.nullOr types.path;
      };
    };

    package = mkOption {
      description = "Kibana package to use";
      default = pkgs.callPackage "${self}/pkgs/kibana.nix" { };
      defaultText = literalExpression "pkgs.kibana";
      type = types.package;
    };

    config = mkOption {
      description = "Kibana extra configuration";
      default = { };
      type = types.attrs;
    };

    paths = mkOption {
      description = "Path related options for elasticsearch";

      type = lib.types.submodule {
        options = {
          data = mkOption {
            description = "path.data in kibana.yaml";
            default = "/var/lib/kibana";
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };

          config = mkOption {
            description = "KBN_PATH_CONF";
            default = "/etc/kibana";
            type = types.str;
            apply = lib.strings.removeSuffix "/";
          };
        };

      };
      default = { };
    };
  };

  config = mkIf cfg.enable {

    systemd.services.kibana = {
      description = "Kibana Service";
      wantedBy = [ "multi-user.target" ];
      after = [
        "network.target"
      ]
      ++ (lib.optional cfg.elasticsearch.local "elasticsearch.target");
      environment = {
        BABEL_CACHE_PATH = "${cfg.paths.data}/.babelcache.json";
        KBN_PATH_CONF = cfg.paths.config;
      };
      serviceConfig = {
        ExecStart = "${cfg.package}/bin/kibana --config ${cfgFile}  --path.data ${cfg.paths.data}";
        User = "kibana";
        WorkingDirectory = cfg.paths.data;
      };
    };
    systemd.tmpfiles.settings.kibana = {
      "${cfg.paths.config}".d = {
        group = "kibana";
        user = "kibana";
        mode = "2750";
      };

      "${cfg.paths.data}".d = {
        group = "kibana";
        user = "kibana";
        mode = "2750";
      };

    };

    environment.systemPackages = [ cfg.package ];

    users.users.kibana = {
      isSystemUser = true;
      description = "Kibana service user";
      group = "kibana";
    };
    users.groups.kibana = { };
  };
}
