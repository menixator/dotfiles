{
  flake.aspects.nixos.apollo.threadfin =
    { config, self, ... }:
    let
      fqdn = "threadfin.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      port = 34400;
      addr = "${host}:${toString port}";
    in
    {
      imports = [ self.modules.nixos.threadfin ];
      # threadfin is not public
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      services.threadfin = {
        enable = true;
        #fixme: Change this
        paths.backup = "/tmp";
        settings = {
          inherit port;
          bindIpAddress = host;
          #httpsThreadfinDomain = fqdn;
          httpThreadfinDomain = "127.0.0.1";
          "authentication.web" = true;
          ThreadfinAutoUpdate = false;
          ssdp = false;
        };
      };

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [ "10.42.42.1" ];
        forceSSL = true;
        useACMEHost = fqdn;
        locations."/" = {
          proxyPass = "http://${addr}";
          proxyWebsockets = true;
        };
      };
    };
}
