{
  flake.aspects.nixos.apollo.prowlarr =
    { config, ... }:
    let
      fqdn = "prowlarr.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      # cant be changed through the module
      port = 9696;
      addr = "${host}:${toString port}";
    in
    {
      # prowlarr is not public
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      services.prowlarr = {
        enable = true;
      };

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [ "10.42.42.1" ];

        forceSSL = true;
        useACMEHost = fqdn;

        locations."/" = {
          proxyPass = "http://${addr}";
          extraConfig = ''
            proxy_read_timeout 300s;
          '';
        };
      };
    };
}
