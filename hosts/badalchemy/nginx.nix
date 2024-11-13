{ config, ... }:
{
  networking.firewall.interfaces.eth.allowedTCPPorts = [ 443 ];

  services.nginx = {
    enable = true;

    defaultListenAddresses = [ "127.0.0.1" ];
    eventsConfig = ''
      worker_connections 51200;
    '';
    appendConfig = ''
      worker_processes 2;
    '';

    streamConfig =
      #nginx 
      ''
        map $ssl_preread_server_name $public_services {
          default other;
          www.dhiraagu.com.mv xtls;
        }

        upstream xtls {
          server 127.0.0.1:6666; # Xray port
        }

        upstream other {
          server 127.0.0.1:4433;
        }

        server {
          listen ${config.hush.badalchemy.ip}:443;
          # TODO: ipv6
          # listen [::]:443 reuseport;
          proxy_pass      $public_services;
          ssl_preread     on;
        }
      '';

    virtualHosts = {
      "_" = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 4433;
            ssl = true;
          }
        ];
        rejectSSL = true;
        extraConfig = ''
          return 444;
        '';
      };
    };
  };

  systemd.services.nginx = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };

  # increase file descriptor limit of file
  systemd.services.nginx.serviceConfig.LimitNOFILE = "infinity";
}
