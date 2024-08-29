{ config, pkgs, ... }:
let
  fqdn = "mesh.${config.hush.primarySLD}";
  host = "127.0.0.1";
  port = 10080;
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
      dns_config = {
        baseDomain = "${config.hush.primarySLD}";
      };
      db_type = "postgres";
      db_host = "/run/postgresql";
      db_name = "headscale";
      db_user = "headscale";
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
