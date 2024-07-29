{
  pkgs,
  self,
  ...
}: {
  systemd.services.wstunnel = {
    description = "Wstunnel server";
    wantedBy = ["multi-user.target"];

    serviceConfig = {
      Type = "simple";
    };

    path = [
      (pkgs.callPackage (import "${self}/pkgs/wstunnel.nix") {})
    ];

    script = ''
      wstunnel server wss://[::]:8080
    '';
  };

  #networking.firewall.allowedTCPPorts = [ 8080 ];
}
