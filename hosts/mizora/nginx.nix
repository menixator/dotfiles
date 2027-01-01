{
  flake.aspects.nixos.mizora.nginx = {
    services.nginx.virtualHosts."_" = {
      default = true;
      rejectSSL = true;
      locations."/".return = "444";
    };
  };
}
