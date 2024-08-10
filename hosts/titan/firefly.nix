{
  pkgs,
  lib,
  config,
  self,
  ...
}:
let
  fqdn = "firefly.${config.hush.primarySLD}";
in
{
  imports = [ ];

  security.acme.primaryEntries = [
    {
      inherit fqdn;
      publicized = false;
    }
  ];

  sops.secrets."firefly/app_key" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = "${self}/secrets/firefly.yaml";
  };

  sops.secrets."firefly/database_key" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = "${self}/secrets/firefly.yaml";
  };

  services.nginx.virtualHosts."${fqdn}" = {
    forceSSL = true;
    useACMEHost = fqdn;
  };

  services.firefly-iii = {
    enable = true;
    dataDir = "/var/lib/firefly-iii";
    enableNginx = true;
    virtualHost = fqdn;
    settings = {
      APP_ENV = "local";
      APP_KEY_FILE = config.sops.secrets."firefly/app_key".path;
      DB_CONNECTION = "pgsql";
      DB_HOST = "localhost";
      DB_PORT = 5432;
      DB_DATABASE = "firefly";
      DB_USERNAME = "firefly";
      DB_PASSWORD_FILE = config.sops.secrets."firefly/database_key".path;
    };
  };
}
