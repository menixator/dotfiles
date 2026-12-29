{
  flake.aspects.nixos.badalchemy.headscale =
    { config, pkgs, ... }:
    # cannot have pre-accepted auth keys for headscale with nixos.
    # https://github.com/NixOS/nixpkgs/issues/204622
    let
      fqdn = "mesh.${config.hush.primarySLD}";
      host = "127.0.0.1";
      port = 10080;

      headscaleACL = pkgs.writeText "headscale-acl.json" (
        builtins.toJSON {
          groups = {
            "group:menixator" = [ "menixator@" ];
            "group:fallenbagel" = [ "fallenbagel@" ];
            "group:operator" = [ "operator@" ];
          };
          hosts = {
            # Define specific host for prometheus
            "password.${config.hush.secondarySLD}" = "100.64.0.3/32";
            "photos.${config.hush.secondarySLD}" = "100.64.0.3/32";
            "jam-host" = "100.64.0.10/32";
            "jam-relay" = "100.64.0.3/32";
          };
          acls = [
            {
              action = "accept";
              src = [ "jam-host" ];
              dst = [
                "jam-relay:29746"
                "jam-relay:29747"
              ];
            }
            {
              action = "accept";
              src = [ "group:menixator" ];
              dst = [ "group:menixator:*" ];
            }
            {
              action = "accept";
              src = [ "group:fallenbagel" ];
              dst = [
                "group:fallenbagel:*"
                "group:operator:*"
                "autogroup:internet:*"
              ];
            }
            {
              action = "accept";
              src = [ "group:operator" ];
              dst = [ "group:operator:*" ];
            }
          ];
        }
      );
    in
    {
      security.acme.primaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      services.nginx.virtualHosts."${fqdn}" = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 4433;
            ssl = true;
            proxyProtocol = true;
          }
        ];
        addSSL = true;
        useACMEHost = fqdn;
        locations."/" = {
          proxyPass = "http://${host}:${toString port}";
          proxyWebsockets = true;
        };
      };

      services.headscale = {
        enable = true;
        address = "127.0.0.1";
        inherit port;
        settings = {
          logtail.enabled = false;
          server_url = "https://${fqdn}";
          ip_prefixes = [ "100.64.0.0/10" ];
          dns = {
            base_domain = "u.${config.hush.primarySLD}";
            nameservers.global = [
              "1.1.1.1"
              "1.0.0.1"
            ];

            extra_records = [
              {
                name = "password.${config.hush.secondarySLD}";
                type = "A";
                # FIXME: need to figure out how to make this dynamic
                # note: it seems that the ip assigned is static to a node
                value = "100.64.0.3";
              }
              {
                name = "immich.${config.hush.secondarySLD}";
                type = "A";
                # FIXME: need to figure out how to make this dynamic
                # note: it seems that the ip assigned is static to a node
                value = "100.64.0.3";
              }
              {
                name = "resume.${config.hush.secondarySLD}";
                type = "A";
                value = "100.64.0.3";
              }
            ];
          };

          database = {
            type = "postgres";
            postgres.host = "/run/postgresql";
            postgres.name = "headscale";
            postgres.user = "headscale";
          };

          policy.path = headscaleACL;
        };
      };

      systemd.services.headscale = {
        after = [ "postgresql.service" ];
        requires = [ "postgresql.service" ];
      };

      services.postgresql = {
        enable = true;
        enableTCPIP = true;
        # major bumps need a manual pg_upgrade
        package = pkgs.postgresql_17;
        ensureUsers = [
          {
            name = "headscale";
            ensureDBOwnership = true;
          }
        ];
        ensureDatabases = [ "headscale" ];
        authentication = pkgs.lib.mkOverride 10 ''
          #type database  DBuser  auth-method
                  local all       all     trust
        '';
      };
    };
}
