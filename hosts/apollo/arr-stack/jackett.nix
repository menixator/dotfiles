{ config, inputs, ... }:
let

  fqdn = "jackett.${config.hush.secondarySLD}";

  host = "127.0.0.1";
  # cant be changed through the module
  port = 9117;
  addr = "${host}:${toString port}";


  dataDir = "/mnt/data/config";
in
{

  # jackett is not public
  security.acme.secondaryEntries = [{ inherit fqdn; publicized = false; }];

  services.jackett = {
    enable = true;
    package =
      # bring jackett from nixpkgs-unstable
      let
        pkgs = import inputs.nixpkgs-unstable {
          system = "x86_64-linux";
        };
      in
      pkgs.jackett;

    group = "media";
    dataDir = "${ dataDir}/jackett";
  };

  services.nginx.virtualHosts."${fqdn}" = {

    forceSSL = true;
    useACMEHost = fqdn;

    listenAddresses = [ "10.42.42.1" ];
    locations."/" = { proxyPass = "http://${addr}"; };
  };
}
