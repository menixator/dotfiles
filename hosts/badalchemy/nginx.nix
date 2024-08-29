{ config, ... }:
{
  networking.firewall.interfaces.eth.allowedTCPPorts = [ 443 ];

  services.nginx = {
    enable = true;

    defaultListenAddresses = [ "127.0.0.1" ];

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
  };
}
