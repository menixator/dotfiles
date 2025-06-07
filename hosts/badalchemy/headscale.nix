{ config, pkgs, ... }:
# cannot have pre-accepted auth keys for headscale with nixos.
# https://github.com/NixOS/nixpkgs/issues/204622
let
  fqdn = "mesh.${config.hush.primarySLD}";
  host = "127.0.0.1";
  port = 10080;

  headscaleACL = pkgs.writeText "headscale-acl.json" (
    builtins.toJSON {
      hosts = {
        # Define specific host for prometheus
        "password.${config.hush.secondarySLD}" = "100.64.0.3/32";
      };
      acls = [
        {
          action = "accept";
          src = [ "menixator" ];
          dst = [ "menixator:*" ];
        }
        {
          action = "accept";
          src = [ "fallenbagel" ];
          dst = [
            "fallenbagel:*"
            "operator:*"
          ];
        }
        {
          action = "accept";
          src = [ "operator" ];
          dst = [
            "operator:*"
          ];
        }
        {
          action = "accept";
          src = [ "yshpie" ];
          dst = [ "yshpie:*" ];
        }
        {
          action = "accept";
          src = [ "yshpie" ];
          dst = [ "password.${config.hush.secondarySLD}:80,443" ]; # Allow only specific access to prometheus on ports 80 and 443
        }
      ];
    }
  );
in
{
  security.acme.primaryEntries = [
    {
      inherit fqdn;
      publicized = true;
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
        extra_records = [
          {
            name = "password.${config.hush.secondarySLD}";
            type = "A";
            # FIXME: need to figure out how to make this dynamic
            # note: it seems that the ip assigned is static to a node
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

  services.postgresql = {
    enable = true;
    enableTCPIP = true;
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
}
