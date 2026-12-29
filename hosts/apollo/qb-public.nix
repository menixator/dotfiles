{
  flake.aspects.nixos.apollo.qb-public =
    { pkgs, config, ... }:
    let
      sld = config.hush.secondarySLD;
      fqdn = "qb-public.${sld}";
      host = "127.0.0.1";
      # cant be changed through the module
      port = 10000;
      addr = "${host}:${toString port}";

      alias = "qbittorrent.${sld}";
    in
    {
      users.users.qbittorrent = {
        isSystemUser = true;
        home = "/mnt/data/config/qbittorrent/";
        group = "media";
      };

      systemd.services.qbittorrent-public = {
        description = "qBittorrent Public Service";
        after = [ "network.target" ];
        enable = true;
        path = [ pkgs.qbittorrent-nox ];
        script = ''
          qbittorrent-nox --configuration=public --webui-port=${toString port}
        '';
        serviceConfig = {
          Type = "simple";
          Restart = "on-failure";
          RestartSec = 5;
          User = "qbittorrent";
          Group = "media";
          # group-writable so sonarr/radarr can hardlink (fs.protected_hardlinks)
          UMask = "0002";
        };
        wantedBy = [ "multi-user.target" ];
      };

      # qb-public is not open to the internet
      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      # adding an alias
      security.acme.certs."${fqdn}".extraDomainNames = [ alias ];

      services.nginx.virtualHosts."${fqdn}" = {
        serverAliases = [ alias ];
        listenAddresses = [ "10.42.42.1" ];
        forceSSL = true;
        useACMEHost = fqdn;

        locations."/" = {
          proxyPass = "http://${addr}";

          extraConfig = ''
              # https://redd.it/6pxd18
              proxy_set_header Host $host;

              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_hide_header   Referer;
              proxy_hide_header   Origin;
              proxy_set_header    Referer                 ''';
              proxy_set_header    Origin                  ''';

              # themepark settings
              #proxy_set_header Accept-Encoding "";
              #sub_filter
              #'</body>'
              #'<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/qbittorrent/nord.css">
              #</body>';
              #sub_filter_once on;
            #'';
        };
      };
    };
}
