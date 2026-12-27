{
  flake.aspects.nixos.apollo.jellyseerr =
    {
      pkgs,
      self,
      config,
      ...
    }:
    let
      fqdn = "request.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      port = 5055;
    in
    {
      imports = [ "${self}/modules/jellyseerr.nix" ];

      services.jellyseerr = {
        enable = true;
        openFirewall = false;
        #package = pkgs.callPackage (import "${self}/pkgs/jellyseerr.nix") { };
        package = pkgs.callPackage (import "${self}/pkgs/jellyseerr.nix") { };
        inherit port;
        databaseConfig = {
          type = "postgres";
          socket = "/run/postgresql/";
          user = "jellyseerr";
          name = "jellyseerr";
          logQueries = "false";
        };
      };

      /*
            nixpkgs.overlays = [
          (self: super: {
            jellyseerr = super.jellyseerr.overrideAttrs (old: {
              src = super.fetchFromGitHub {
                owner = "fallenbagel";
                repo = "jellyseerr";
                rev = "eee9a025d246c72bcd3aca753d9e49c1f8f064ea";
                hash = "sha256-pBBm3IjTRzOhEz7/0qrvs8TQPdoHpfZT0OKK0wjUDHY=";
              };
            });
          })
        ];
      */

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
}
