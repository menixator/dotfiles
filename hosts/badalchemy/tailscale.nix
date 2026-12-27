{
  flake.aspects.nixos.badalchemy.tailscale = _: {
    services.tailscale = {
      enable = true;
      interfaceName = "mesh";
      useRoutingFeatures = "server";
    };

    # open tailscale port publicly
    networking.firewall.interfaces.eth.allowedUDPPorts = [ 41641 ];
    networking.firewall.extraInputRules = ''
      iifname "mesh" accept
    '';
  };
}
