{ config, self, ... }:

let
  hush = config.hush.badalchemy;

  inherit (hush) ip;
  inherit (hush) netmask;
  gw = hush.gateway;

in
{

  imports = [ "${self}/modules/dns-ready.nix" ];
  services.dns-ready.enable = true;

  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", ATTR{address}=="f2:3c:94:fb:e9:30" NAME="eth"
  '';

  networking.nameservers = [ "1.1.1.1" ];

  # static ip assignment
  networking = {
    interfaces.eth = {
      ipv4.addresses = [
        {
          address = ip;
          prefixLength = netmask;
        }
      ];
    };
    defaultGateway = gw;
  };
}
