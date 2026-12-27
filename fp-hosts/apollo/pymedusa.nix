{
  flake.aspects.nixos.apollo.pymedusa =
    {
      pkgs,
      self,
      config,
      ...
    }:
    let
      sld = config.hush.secondarySLD;
      fqdn = "pymedusa.${sld}";
      host = "127.0.0.1";
      # cant be changed through the module
      port = 8081;
      addr = "${host}:${toString port}";
    in
    {
      imports = [ "${self}/modules/pymedusa.nix" ];

      # pymedusa is not public
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      services.pymedusa = {
        enable = true;
        dataDir = "/mnt/data/config/pymedusa";
        # TODO: investigate why we have to run it as jellyfin user
        # FIXME: perm issue
        user = "jellyfin";
        group = "media";
        package = pkgs.callPackage (import "${self}/pkgs/pymedusa.nix") { };
      };

      systemd.services.pymedusa.serviceConfig = {
        # Needed so that the bindpath destination folder is not created in the host
        TemporaryFileSystem = "/mnt:mode=0775";
        BindPaths = [
          "/mnt/cosmos:/mnt/rclone/media"

          # mounting the config folder
          "/mnt/data/config:/mnt/data/config"

          # mounting the downloads folder
          "/mnt/hestia/downloads:/mnt/hestia/downloads"
        ];
      };

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [ "10.42.42.1" ];
        forceSSL = true;
        useACMEHost = fqdn;
        locations."/" = {
          proxyPass = "http://${addr}";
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
    };
}
