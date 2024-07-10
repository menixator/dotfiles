{ config, pkgs, lib, ... }: {
  # Mae jellyfin secrets available
  sops.secrets."jellyfin/cert" = {
    format = "yaml";
    sopsFile = ../../secrets/jellyfin.yaml;
    owner = "nginx";
    group = "nginx";
  };

  sops.secrets."jellyfin/key" = {
    format = "yaml";
    sopsFile = ../../secrets/jellyfin.yaml;
    owner = "nginx";
    group = "nginx";
  };

  sops.secrets."jellyseerr/cert" = {
    format = "yaml";
    sopsFile = ../../secrets/jellyseerr.yaml;
    owner = "nginx";
    group = "nginx";
  };

  sops.secrets."jellyseerr/key" = {
    format = "yaml";
    sopsFile = ../../secrets/jellyseerr.yaml;
    owner = "nginx";
    group = "nginx";
  };


  # start nginx after wireguard
  systemd.services.nginx.after = [ "wireguard-wg-admin.service" ];
  services.nginx = {
    enable = true;
    # Command used to generate: openssl dhparam -out dhparam.pem 2048
    #sslDhparam = "/etc/nginx/dhparam.pem";
    clientMaxBodySize = "20m";
    commonHttpConfig =
      let
        realIpsFromList =
          lib.strings.concatMapStringsSep "\n" (x: "set_real_ip_from  ${x};");
        fileToList = x: lib.strings.splitString "\n" (builtins.readFile x);
        cfipv4 = fileToList (pkgs.fetchurl {
          url = "https://www.cloudflare.com/ips-v4";
          sha256 = "0ywy9sg7spafi3gm9q5wb59lbiq0swvf0q3iazl0maq1pj1nsb7h";
        });
        cfipv6 = fileToList (pkgs.fetchurl {
          url = "https://www.cloudflare.com/ips-v6";
          sha256 = "1ad09hijignj6zlqvdjxv7rjj8567z357zfavv201b9vx3ikk7cy";
        });
      in
      ''
          ${realIpsFromList cfipv4}
          ${realIpsFromList cfipv6}
          real_ip_header CF-Connecting-IP;

        # refuse to serve
        server {
          listen ${ config.hush.apollo.ip }:443 ssl;
          ssl_certificate /etc/ssl/certs/null.crt;
          ssl_certificate_key /etc/ssl/certs/null.key;
          server_name ${ config.hush.apollo.ip } "" _;
          ssl_reject_handshake on;
          return 444;
        }
      '';

    virtualHosts =
      let secondarySLD = config.hush.secondarySLD;
      in
      {

        "jellyfin.${secondarySLD}" = {
          listenAddresses = [
            "127.0.0.1"
            config.hush.apollo.ip
          ];
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:8096";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Protocol $scheme;
              proxy_set_header X-Forwarded-Host $http_host;

              # Disable buffering when the nginx proxy gets very resource heavy upon streaming
              proxy_buffering off;
            '';
          };
          sslCertificate = "/run/secrets/jellyfin/cert";
          sslCertificateKey = "/run/secrets/jellyfin/key";
          #sslCertificate = "/mnt/temp-certs/fullchain.pem";
          #sslCertificateKey = "/mnt/temp-certs/privkey.pem";
          locations."/socket" = {
            # Proxy Jellyfin Websockets traffic
            proxyPass = "http://127.0.0.1:8096";
            extraConfig = ''
              proxy_http_version 1.1;
              proxy_set_header Upgrade $http_upgrade;
              proxy_set_header Connection "upgrade";
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Protocol $scheme;
              proxy_set_header X-Forwarded-Host $http_host;
            '';
          };
          /*locations."/web/" = {
            proxyPass = "http://127.0.0.1:8096";
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Protocol $scheme;
              proxy_set_header X-Forwarded-Host $http_host;
            '';
          };*/
          extraConfig = ''
            client_max_body_size 20M;
            add_header X-XSS-Protection "1; mode=block";
            add_header X-Content-Type-Options "nosniff";
            add_header Strict-Transport-Security "max-age=31536000" always;
            ssl_stapling on;
            ssl_stapling_verify on;
            access_log /var/log/nginx/access.log;
            error_log /var/log/nginx/error.log;
            set_real_ip_from 127.0.0.1;
            real_ip_header X-Forwarded-For;
          '';
        };
        "request.${secondarySLD}" = {
          listenAddresses = [ "127.0.0.1" "[::1]" ];
          forceSSL = true;
          sslCertificate = "/run/secrets/jellyseerr/cert";
          sslCertificateKey = "/run/secrets/jellyseerr/key";
          locations."/" = {
            proxyPass = "http://127.0.0.1:5055";
            extraConfig = ''
              proxy_set_header Referer $http_referer;
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Real-Port $remote_port;
              proxy_set_header X-Forwarded-Host $host:$remote_port;
              proxy_set_header X-Forwarded-Server $host;
              proxy_set_header X-Forwarded-Port $remote_port;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
            '';
          };
        };

        "accounts.${secondarySLD}" = {
          listenAddresses = [ "127.0.0.1" "[::1]" ];
          locations."/" = {
            proxyPass = "http://127.0.0.1:8056";
            extraConfig = ''
              http2_push_preload on;
              proxy_set_header Referer $http_referer;
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Real-Port $remote_port;
              proxy_set_header X-Forwarded-Host $host:$remote_port;
              proxy_set_header X-Forwarded-Server $host;
              proxy_set_header X-Forwarded-Port $remote_port;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
            '';
          };
        };

      };
  };
}


