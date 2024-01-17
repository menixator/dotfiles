{ pkgs, lib, config, ... }: {
  imports = [ ];

  sops.secrets."firefly/app_key" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = ../../secrets/firefly.yaml;
  };

  sops.secrets."firefly/key" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = ../../secrets/firefly.yaml;
  };

  sops.secrets."firefly/cert" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = ../../secrets/firefly.yaml;
  };

  sops.secrets."firefly/database_key" = {
    mode = "770";
    owner = "firefly-iii";
    group = "nginx";
    format = "yaml";
    sopsFile = ../../secrets/firefly.yaml;
  };


  services.firefly-iii =
    let primarySLD = config.hush.primarySLD;
    in
    {
      enable = true;
      appURL = "firefly.${primarySLD}";
      appKeyFile = config.sops.secrets."firefly/app_key".path;
      hostname = "firefly.example.org";
      config = {
        # use UTC time for the server
        TZ = "UTC";
      };
      nginx = {
        serverAliases = [ "firefly.${primarySLD}" ];
        forceSSL = true;
        enableACME = false;
        sslCertificate = "/run/secrets/firefly/cert";
        sslCertificateKey = "/run/secrets/firefly/key";
      };
      #database.type = "sqlite";
      #database.createLocally = false;
      ## needs to be touched
      #database.name = "/var/lib/firefly-iii/firefly.db";

      database.type = "pgsql";
      database.name = "firefly";
      database.user = "firefly";
      database.port = 5432;
      database.passwordFile = config.sops.secrets."firefly/database_key".path;
      group = "nginx";
    };
}
