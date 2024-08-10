{ config, ... }:
let
  fqdn = "bazarr.${config.hush.secondarySLD}";
  host = "127.0.0.1";
  # cant be changed through the module
  port = 6767;
  addr = "${host}:${toString port}";
in
{
  # bazarr is not public
  security.acme.secondaryEntries = [
    {
      inherit fqdn;
      publicized = false;
    }
  ];

  services.bazarr = {
    enable = true;
    group = "media";
  };

  services.nginx.virtualHosts."${fqdn}" = {
    listenAddresses = [ "10.42.42.1" ];

    forceSSL = true;
    useACMEHost = fqdn;

    locations."/" = {
      proxyPass = "http://${addr}";
    };
  };
}
