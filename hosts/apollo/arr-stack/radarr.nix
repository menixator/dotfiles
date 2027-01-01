{
  flake.aspects.nixos.apollo.radarr =
    {
      config,
      ...
    }:
    let
      fqdn = "radarr.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      # cant be changed through the module
      port = 7878;
      addr = "${host}:${toString port}";

      dataDir = "/mnt/data/config";
    in
    {
      # radarr is not public
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      services.radarr = {
        enable = true;
        group = "media";
        dataDir = "${dataDir}/radarr";
      };

      systemd.services.radarr.serviceConfig = {
        # Needed so that the bindpath destination folder is not created in the host
        TemporaryFileSystem = "/mnt:mode=0775";
        BindPaths = [
          "/mnt/cosmos:/mnt/rclone/media"

          # mounting the config folder
          "/mnt/data/config:/mnt/data/config"

          # mounting the downloads folder
          #"/mnt/hestia/downloads:/mnt/hestia/downloads"
        ];
      };

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [ "10.42.42.1" ];

        forceSSL = true;
        useACMEHost = fqdn;

        locations."/" = {
          proxyPass = "http://${addr}";

          extraConfig = ''
            proxy_read_timeout 300s;
            proxy_set_header Accept-Encoding "";
            sub_filter
            '</head>'
            '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/radarr/radarr-base.css">
            <link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/addons/radarr/radarr-darker/radarr-darker.css">
            </head>';
            sub_filter_once on;
          '';
        };
      };
    };
}
