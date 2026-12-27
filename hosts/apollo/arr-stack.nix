{
  flake.aspects.nixos.apollo.arr-stack = _: {
    #open nginx port on wireguard interface
    networking.firewall.interfaces.wg-admin.allowedTCPPorts = [
      80
      443
    ];
  };
}
