{ pkgs, config, ... }:

let sld = config.hush.secondarySLD;
in
{
  users.groups.media = { };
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
      qbittorrent-nox --configuration=public --webui-port=10000
    '';
    serviceConfig = {
      Type = "simple";
      Restart = "on-failure";
      RestartSec = 5;
      User = "qbittorrent";
      Group = "media";
    };
    wantedBy = [ "multi-user.target" ];
  };
  services.nginx.virtualHosts."qbittorrent.${sld} qb-public.${sld}" =
    {
      listenAddresses = [ "10.42.42.1" ];
      forceSSL = true;
      useACMEHost = "qb-public.${sld}";

      locations."/" = {
        proxyPass = "http://127.0.0.1:10000";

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

  systemd.services.qbittorrent-private = {
    description = "qBittorrent Private Service";
    after = [ "network.target" ];
    enable = true;
    path = [ pkgs.qbittorrent-nox ];
    script = ''
      qbittorrent-nox --configuration=private --webui-port=10001
    '';
    serviceConfig = {
      Type = "simple";
      Restart = "on-failure";
      RestartSec = 5;
      User = "qbittorrent";
      Group = "media";
    };
    wantedBy = [ "multi-user.target" ];
  };
  services.nginx.virtualHosts."qb-private.${sld}" = {
    listenAddresses = [ "10.42.42.1" ];

    forceSSL = true;
    useACMEHost = "qb-private.${sld}";

    locations."/" = {
      proxyPass = "http://127.0.0.1:10001";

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
        proxy_set_header Accept-Encoding "";
        sub_filter
        '</body>'
        '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/vuetorrent/space-gray.css">
        </body>';
        sub_filter_once on;
      '';
    };
  };
}
