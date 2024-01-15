{ pkgs, ... }: {
  services.coredns = {
    enable = true;
    config = ''
      . {
        forward . 172.16.30.10
        bind 172.16.30.1 
      }
    '';
  };

  systemd.services.coredns.after = [ "dns-dummy.service" ];

  networking.interfaces.dns-dummy.useDHCP = false;

  systemd.services.dns-dummy =
    let
      interfaceName = "dns-dummy";
      ipAddress = "172.16.30.1";
    in
    {
      description = "DNS Dummy Interface";
      after = [ "wireguard-dns-nat.service" ];
      wants = [ "network.target" ];
      before = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      path = [ pkgs.iproute2 ];

      # TODO: does this affect things?
      #unitConfig.ConditionCapability = "CAP_NET_ADMIN";
      unitConfig.DefaultDependencies = false;

      reloadIfChanged = true;

      script = ''
        ip link add ${interfaceName} type dummy
        ip addr add ${ipAddress} dev ${interfaceName}
      '';

      preStop = ''
        ip link delete ${interfaceName}
      '';

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
    };
}
