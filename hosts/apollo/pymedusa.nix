{ pkgs, self, import', ... }: {
  imports = [ "${self}/modules/pymedusa.nix" ];

  services.pymedusa = {
    enable = true;
    dataDir = "/mnt/data/config/pymedusa";
    group = "media";
    package = (pkgs.callPackage (import' /pkgs/pymedusa.nix) { });
  };

  services.nginx.virtualHosts."pymedusa.apollo pymedusa" = {
    listenAddresses = [ "10.42.42.1" ];
    locations."/" = { proxyPass = "http://127.0.0.1:8081"; };
  };
}
