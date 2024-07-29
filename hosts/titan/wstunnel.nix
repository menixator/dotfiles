{
  pkgs,
  self,
  ...
}: {
  systemd.services.wstunnel = {
    description = "Wstunnel client";
    wantedBy = ["multi-user.target"];

    serviceConfig = {
      Type = "simple";
    };

    path = [
      (pkgs.callPackage (import "${self}/pkgs/wstunnel.nix") {})
    ];

    script = ''
      wstunnel --log-lvl TRACE client -L tproxy+tcp://[::]:1212 -L tproxy+udp://[::]:1212?timeout_sec=10  wss://example.org:8080
    '';
  };
}
