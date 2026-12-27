{
  flake.aspects.nixos.apollo.tailscale = _: {
    services.tailscale = {
      enable = true;
      interfaceName = "mesh";
    };

    # open tailscale port publicly
    networking.firewall.interfaces.eth.allowedUDPPorts = [ 41641 ];
    networking.firewall.extraInputRules = ''
      iifname "mesh" accept
    '';
  };
}
