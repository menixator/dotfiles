{
  flake.aspects.nixos.common.firewall = {
    networking.nftables.enable = true;

    networking.firewall = {
      logRefusedConnections = true;
      logRefusedPackets = true;
      logReversePathDrops = true;
    };
  };
}
