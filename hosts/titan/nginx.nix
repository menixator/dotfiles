{ config, pkgs, ... }: {

  services.nginx =
    let toProxyPassAddr = addr: if addr == "0.0.0.0" then "127.0.0.1" else addr;
    in {
      enable = true;
      virtualHosts =
        let
          primarySLD = config.hush.primarySLD;
          fqdn = "vault.${primarySLD}";
        in
        {
          "${fqdn}" =
            let
              vaultwarden = config.services.vaultwarden;
              host = toProxyPassAddr vaultwarden.config.rocketAddress;
              port = toString vaultwarden.config.rocketPort;
            in
            {
              forceSSL = true;
              useACMEHost = fqdn;
              locations."/" = { proxyPass = "http://${host}:${port}"; };
            };


          "adguard.${primarySLD}" =
            let
              adguard = config.services.adguardhome;
              host = toProxyPassAddr adguard.host;
              port = toString adguard.port;

            in
            {
              forceSSL = true;
              useACMEHost = "adguard.${primarySLD}";
              locations."/" = { proxyPass = "http://${host}:${port}"; };
            };

          "_" = {
            rejectSSL = true;
            extraConfig = ''
              return 444;
            '';
          };
        };
    };
}
