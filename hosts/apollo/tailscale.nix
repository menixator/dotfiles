_: {
  services.tailscale = {
    enable = true;
    interfaceName = "mesh";
  };

  # open tailscale port publicly
  networking.firewall.interfaces.eth.allowedUDPPorts = [ 41641 ];
}
