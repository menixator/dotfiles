{ config, pkgs, lib, ... }: {
  # start nginx after wireguard
  systemd.services.nginx.after = [ "wireguard-wg-admin.service" ];

  services.nginx = {
    # Reload nginx when configuration file changes (instead of restart). The
    # configuration file is exposed at /etc/nginx/nginx.conf. See also
    # systemd.services.*.restartIfChanged.
    enableReload = true; 

    enable = true;
    # Command used to generate: openssl dhparam -out dhparam.pem 2048
    #sslDhparam = "/etc/nginx/dhparam.pem";
    clientMaxBodySize = "20m";
    commonHttpConfig =
      ''
        # refuse to serve
        server {
          listen ${ config.hush.apollo.ip }:443  ssl;
          listen 10.42.42.1:443 ssl;
          ssl_certificate /etc/ssl/certs/null.crt;
          ssl_certificate_key /etc/ssl/certs/null.key;
          server_name ${ config.hush.apollo.ip } "" _;
          ssl_reject_handshake on;
          return 444;
        }
      '';
  };
}


