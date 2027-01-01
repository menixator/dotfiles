{
  flake.aspects.nixos.mizora.vaultwarden =
    {
      config,
      self,
      ...
    }:
    let
      fqdn = "vault.${config.hush.primarySLD}";
      host = "127.0.0.1";
      port = 10001;
      envFile = config.sops.secrets."vaultwarden.env".path;
    in
    {
      imports = [ self.aspects.nixos.mizora.nginx ];
      services.nginx.enable = true;

      sops.secrets."vaultwarden.env" = {
        format = "dotenv";
        sopsFile = "${self}/secrets/mizora/vaultwarden.env";
      };
      security.acme.primaryEntries = [
        {
          inherit fqdn;
          publicized = false;
        }
      ];

      networking.hosts."127.0.0.1" = [ fqdn ];
      services.nginx.virtualHosts."${fqdn}" = {
        forceSSL = true;
        useACMEHost = fqdn;

        locations."/" = {
          proxyPass = "http://vaultwarden";
        };

        extraConfig =
          #nginx
          ''
            client_max_body_size 525M;

            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;

            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            # If you use Cloudflare proxying, replace $remote_addr with $http_cf_connecting_ip
            # See https://developers.cloudflare.com/support/troubleshooting/restoring-visitor-ips/restoring-original-visitor-ips/#nginx-1
            # alternatively use ngx_http_realip_module
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;

          '';
      };
      services.nginx.appendHttpConfig =
        #nginx
        ''
          # The `upstream` directives ensure that you have a http/1.1 connection
          # This enables the keepalive option and better performance
          #
          # Define the server IP and ports here.
          upstream vaultwarden {
            zone vaultwarden 64k;
            server ${host}:${builtins.toString port};
            keepalive 2;
          }

          # Needed to support websocket connections
          # See: https://nginx.org/en/docs/http/websocket.html
          # Instead of "close" as stated in the above link we send an empty value.
          # Else all keepalive connections will not work.
          map $http_upgrade $connection_upgrade {
              default upgrade;
              '''      "";
          }

        '';

      services.vaultwarden = {
        enable = true;
        config = {
          domain = "https://${fqdn}";
          signupsAllowed = true;
          rocketAddress = host;
          rocketPort = port;
          rocketLog = "critical";
          # rocket's TLS is considered immature and it is recommended to use something
          # else to terminate the TLS like nginx
          #rocketTLS = ''
          #  {certs="...",key="..."}
          #'';
        };
        dbBackend = "sqlite";
      };

      systemd.services.vaultwarden.environment.NODE_ENV = "/";
      systemd.services.vaultwarden.serviceConfig.EnvironmentFile = [
        envFile
      ];
    };
}
