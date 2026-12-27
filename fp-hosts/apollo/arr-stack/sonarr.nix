{
  flake.aspects.nixos.apollo.sonarr =
    { config, ... }:
    let
      fqdn = "sonarr.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      # cant be changed through the module
      port = 8989;
      addr = "${host}:${toString port}";

      dataDir = "/mnt/data/config";
    in
    {
      # sonarr is not public
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      # Sonarr uses deprecated version of dotnet
      # https://github.com/Sonarr/Sonarr/issues/6597
      nixpkgs.config.permittedInsecurePackages = [
        "dotnet-sdk-6.0.428"
        "aspnetcore-runtime-6.0.36"
      ];

      services.sonarr = {
        enable = true;
        group = "media";
        dataDir = "${dataDir}/sonarr";
      };

      systemd.services.sonarr.serviceConfig = {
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
        };

        extraConfig = ''
           proxy_set_header Accept-Encoding "";
           sub_filter
          '</head>'
          '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/sonarr/sonarr-base.css">
          <link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/addons/sonarr/sonarr-darker/sonarr-darker.css">
          </head>';
          sub_filter_once on;
        '';
      };
    };
}
