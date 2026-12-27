{
  flake.aspects.nixos.badalchemy.nginx =
    { config, ... }:
    {
      networking.firewall.interfaces.eth.allowedTCPPorts = [ 443 ];

      services.nginx = {
        enable = true;

        defaultListenAddresses = [ "127.0.0.1" ];
        eventsConfig = ''
          worker_connections 51200;
        '';
        workerProcesses = 2;

        streamConfig =
          #nginx
          ''
            map $ssl_preread_server_name $public_services {
              default other;
              www.dhiraagu.com.mv xtls;
              sg.jellyfin.${config.hush.secondarySLD} jellyfin_relay;
            }

            upstream xtls {
              server 127.0.0.1:6666; # Xray port
            }

            upstream jellyfin_relay {
              server ${config.hush.apollo.ip}:8443;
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
              proxy_protocol on;
            }

          '';
        appendHttpConfig =
          #nginx
          ''
            set_real_ip_from 127.0.0.1;
            real_ip_header proxy_protocol;
            proxy_set_header X-Real-IP $proxy_protocol_addr;
            proxy_set_header X-Fowarded-For $proxy_protocol_addr;
            access_log /var/log/nginx/access.log combined;
            access_log syslog:server=unix:/dev/log;
          '';

        virtualHosts = {
          "_" = {
            listen = [
              {
                addr = "127.0.0.1";
                port = 4433;
                ssl = true;
                proxyProtocol = true;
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
    };
}
