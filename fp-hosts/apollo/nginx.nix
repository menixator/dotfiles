{
  flake.aspects.nixos.apollo.nginx =
    { config, ... }:
    {
      # start nginx after wireguard
      systemd.services.nginx.after = [ "wireguard-wg-admin.service" ];

      # Otherwise nginx cannot bind to nonlocal addresses
      # Without it, nginx will give you error logs with '(99: Cannot assign requested address)'
      # very weird since its a wireguard interface?

      # unrelated but interesting read
      # https://oswalt.dev/2022/02/non-local-address-binds-in-linux/
      boot.kernel.sysctl = {
        "net.ipv4.ip_nonlocal_bind" = true;
      };

      # open port 443 publicly
      networking.firewall.interfaces.eth.allowedTCPPorts = [
        443
        80
      ];

      services.nginx = {
        # Reload nginx when configuration file changes (instead of restart). The
        # configuration file is exposed at /etc/nginx/nginx.conf. See also
        # systemd.services.*.restartIfChanged.
        enableReload = true;

        enable = true;
        # Command used to generate: openssl dhparam -out dhparam.pem 2048
        #sslDhparam = "/etc/nginx/dhparam.pem";
        clientMaxBodySize = "20m";
        commonHttpConfig = ''
          # refuse to serve
          server {
            listen ${config.hush.apollo.ip}:443  ssl;
            listen 10.42.42.1:443 ssl;
            ssl_certificate /etc/ssl/certs/null.crt;
            ssl_certificate_key /etc/ssl/certs/null.key;
            server_name ${config.hush.apollo.ip} "" _;
            ssl_reject_handshake on;
            return 444;
          }
        '';
      };
    };
}
