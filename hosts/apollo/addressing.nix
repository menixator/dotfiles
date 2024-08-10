{ config, ... }:
let
  hush = config.hush.apollo;

  ip = hush.ip;
  netmask = hush.netmask;
  gw = hush.gateway;

  ip6 = hush.ip6;
  netmask6 = hush.netmask6;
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
}
