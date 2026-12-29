{
  flake.aspects.nixos.apollo.webdav-share =
    { self, config, ... }:
    let
      sld = config.hush.secondarySLD;
      fqdn = "breathprayingswebdav.${sld}";
      host = "127.0.0.1";
      port = 58210;

      envFile = config.sops.secrets."webdav.env".path;
    in
    {
      sops.secrets."webdav.env" = {
        format = "dotenv";
        sopsFile = "${self}/secrets/webdav.env";
      };

      services.talos.tables.talos.sets.wl_public.variants.ipv4.entries = [
        "192.0.2.1"
      ];

      services.webdav = {
        enable = true;
        user = "webdav";
        group = "webdav";
        environmentFile = envFile;
        settings = {
          address = "${toString host}";
          inherit port;
          directory = "/mnt";
          modify = false;
          behindProxy = true;
          permissions = "R";
          users = [
            {
              username = "{env}ENV_USERNAME";
              password = "{env}ENV_PASSWORD";
            }
          ];
          readonly = true;
        };
      };

      systemd.services.webdav.serviceConfig = {
        # Needed so that the bindpath destination folder is not created in the host
        TemporaryFileSystem = "/mnt:mode=0755";
        BindPaths = [
          "/mnt/cosmos/Animatedseries:/mnt/Animatedseries"
          "/mnt/cosmos/Anime:/mnt/Anime"
          "/mnt/cosmos/Animemovies:/mnt/Animemovies"
          "/mnt/cosmos/Cartoon:/mnt/Cartoon"
          "/mnt/cosmos/documentary:/mnt/documentary"
          "/mnt/cosmos/Hindi:/mnt/Hindi"
          "/mnt/cosmos/K-Drama:/mnt/K-Drama"
          "/mnt/cosmos/J-Drama:/mnt/J-Drama"
          "/mnt/cosmos/Kids:/mnt/Kids"
          "/mnt/cosmos/Movies:/mnt/Movies"
          "/mnt/cosmos/Series:/mnt/Series"
          "/mnt/cosmos/reality:/mnt/reality"
        ];
      };

      users.users.webdav = {
        isSystemUser = true;
        group = "webdav";
      };

      users.groups.webdav = { };

      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = true;
        }
      ];

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [
          host
          config.hush.apollo.ip
        ];
        forceSSL = true;
        useACMEHost = fqdn;
        locations."/" = {
          proxyPass = "http://${host}:${toString port}";
          extraConfig = ''
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header REMOTE-HOST $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header Host $host;
            proxy_redirect off;
          '';
        };
      };
    };
}
