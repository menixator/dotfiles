{
  flake.modules.nixos.kibana =
    {
      config,
      lib,
      pkgs,
      self,
      ...
    }:

    with lib;

    let
      cfg = config.services.kibana;
      yaml = pkgs.formats.yaml { };
      cfgFile = yaml.generate "kibana.yaml" cfg.config;

    in
    {
      options.services.kibana = {
        enable = mkEnableOption "kibana service";

        waitForElasticsearch = mkOption {
          description = ''
            Whether to wait for elasticsearch. This would make kibana wait till the elasticsearch.target has been reached
          '';
          type = types.bool;
          default = false;
        };

        acme = mkOption {
          type = lib.types.submodule {
            options = {
              enable = mkEnableOption "Use security.acme generated certs";
              name = mkOption {
                description = "hostname";
                type = types.str;
              };
            };
          };
          default = { };
        };

        package = mkOption {
          description = "Kibana package to use";
          default = pkgs.callPackage "${self}/pkgs/kibana.nix" { };
          defaultText = literalExpression "pkgs.kibana";
          type = types.package;
        };

        config = mkOption {
          description = "Kibana configuration";
          default = { };
          type = types.submodule {
            freeformType = yaml.type;
          };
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

        services.kibana.config =

          let
            certs = config.security.acme.certs."${cfg.acme.name}".directory;
          in

          lib.mkIf cfg.acme.enable {
            server.ssl = {
              enabled = true;
              certificate = "${certs}/fullchain.pem";
              key = "${certs}/key.pem";
            };
          };
        systemd.services.kibana = {
          description = "Kibana Service";
          wantedBy = [ "multi-user.target" ];
          after = [
            "network.target"
          ]
          ++ (lib.optional cfg.waitForElasticsearch "elasticsearch.target");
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
    };
}
