{ pkgs, self, import', ... }: {
  imports = [ "${self}/modules/pymedusa.nix" ];

  services.pymedusa = {
    enable = true;
    dataDir = "/mnt/data/config/pymedusa";
    user = "jellyfin";
    group = "media";
    package = (pkgs.callPackage (import' /pkgs/pymedusa.nix) { });
  };

  services.nginx.virtualHosts."pymedusa.apollo pymedusa" = {
    listenAddresses = [ "10.42.42.1" ];
    locations."/" = {
      proxyPass = "http://127.0.0.1:8081";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Protocol $scheme;
        proxy_set_header X-Forwarded-Host $http_host;
        proxy_set_header X-Forwarded-Server $host;
        proxy_set_header X-Forwarded-Port 80;
      '';
    };
  };
}
