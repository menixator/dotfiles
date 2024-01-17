{ config, pkgs, ... }: {

  # Make secrets available
  sops.secrets."vaultwarden/cert" = {
    format = "yaml";
    sopsFile = ../../secrets/vaultwarden.yaml;
    owner = "nginx";
    group = "nginx";
  };

  sops.secrets."vaultwarden/key" = {
    format = "yaml";
    sopsFile = ../../secrets/vaultwarden.yaml;
    owner = "nginx";
    group = "nginx";
  };

  services.nginx =
    let toProxyPassAddr = addr: if addr == "0.0.0.0" then "127.0.0.1" else addr;
    in {
      enable = true;
      virtualHosts =
        let primarySLD = config.hush.primarySLD;
        in
        {
          "vault.${primarySLD}" =
            let
              vaultwarden = config.services.vaultwarden;
              host = toProxyPassAddr vaultwarden.config.rocketAddress;
              port = toString vaultwarden.config.rocketPort;
            in
            {
              forceSSL = true;
              locations."/" = { proxyPass = "http://${host}:${port}"; };
              sslCertificate = "/run/secrets/vaultwarden/cert";
              sslCertificateKey = "/run/secrets/vaultwarden/key";
            };

          #"jellyfin.finolhu jellyfin" = {
          #  locations."/" = {
          #    proxyPass = "http://127.0.0.1:8096";
          #    extraConfig = ''
          #      #https://jellyfin.org/docs/general/networking/nginx/

          #      # Proxy main Jellyfin traffic
          #      proxy_set_header Host $host;
          #      proxy_set_header X-Real-IP $remote_addr;
          #      proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          #      proxy_set_header X-Forwarded-Proto $scheme;
          #      proxy_set_header X-Forwarded-Protocol $scheme;
          #      proxy_set_header X-Forwarded-Host $http_host;

          #      # Disable buffering when the nginx proxy gets very resource heavy upon streaming
          #      proxy_buffering off;
          #    '';
          #  };
          #  locations."/web/" = {
          #    proxyPass = "http://127.0.0.1:8096";

          #    extraConfig = ''
          #      # Proxy main Jellyfin traffic
          #      proxy_set_header Host $host;
          #      proxy_set_header X-Real-IP $remote_addr;
          #      proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          #      proxy_set_header X-Forwarded-Proto $scheme;
          #      proxy_set_header X-Forwarded-Protocol $scheme;
          #      proxy_set_header X-Forwarded-Host $http_host;
          #    '';
          #  };

          #  locations."/socket" = {
          #    proxyPass = "http://127.0.0.1:8096";
          #    extraConfig = ''
          #      # Proxy Jellyfin Websockets traffic
          #      proxy_http_version 1.1;
          #      proxy_set_header Upgrade $http_upgrade;
          #      proxy_set_header Connection "upgrade";
          #      proxy_set_header Host $host;
          #      proxy_set_header X-Real-IP $remote_addr;
          #      proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          #      proxy_set_header X-Forwarded-Proto $scheme;
          #      proxy_set_header X-Forwarded-Protocol $scheme;
          #      proxy_set_header X-Forwarded-Host $http_host;
          #    '';
          #  };

          #};

          #"sonarr.finolhu sonarr" = {
          #  locations."/" = { proxyPass = "http://127.0.0.1:8989"; };
          #};

          #"radarr.finolhu radarr" = {
          #  locations."/" = { proxyPass = "http://127.0.0.1:7878"; };
          #};

          #"qbittorrent.finolhu qbittorrent" = {
          #  locations."/" = {
          #    proxyPass = "http://127.0.0.1:8080";

          #    extraConfig = ''
          #      # https://redd.it/6pxd18
          #      proxy_set_header Host $host;

          #      proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          #      proxy_set_header X-Forwarded-Proto $scheme;
          #      proxy_hide_header   Referer;
          #      proxy_hide_header   Origin;
          #      proxy_set_header    Referer                 ''';
          #      proxy_set_header    Origin                  ''';

          #      # themepark settings
          #      proxy_set_header Accept-Encoding "";
          #      sub_filter
          #      '</body>'
          #      '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/qbittorrent/nord.css">
          #      </body>';
          #      sub_filter_once on;
          #    '';

          #  };
          #};

          "adguard.finolhu adguard" =
            let
              adguard = config.services.adguardhome;
              host = toProxyPassAddr adguard.host;
              port = toString adguard.port;
            in
            { locations."/" = { proxyPass = "http://${host}:${port}"; }; };
        };
    };
}
