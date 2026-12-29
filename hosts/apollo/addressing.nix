{
  flake.aspects.nixos.apollo.addressing =
    { config, ... }:
    let
      hush = config.hush.apollo;

      inherit (hush) ip;
      inherit (hush) netmask;
      gw = hush.gateway;

      inherit (hush) ip6;
      inherit (hush) netmask6;
      gw6 = hush.gateway6;

      mac = "08:bf:b8:15:71:76";
      iface = "eth";
    in
    {

      # rename the external iface based on the MAC of the iface

      services.udev.extraRules = ''SUBSYSTEM=="net", ATTR{address}=="${mac}", NAME="${iface}"'';

      # static ip assignment
      networking = {
        interfaces."${iface}" = {
          ipv4.addresses = [
            {
              address = ip;
              prefixLength = netmask;
            }
          ];

          ipv6.addresses = [
            {
              address = ip6;
              prefixLength = netmask6;
            }
          ];
        };

        defaultGateway6 = {
          address = gw6;
          interface = iface;
        };

        defaultGateway = gw;
      };
    };
}
