_: {
  # https://dataswamp.org/~solene/2022-06-02-nixos-local-cache.html
  systemd.services.nginx.serviceConfig.ReadWritePaths = [ "/mnt/aphrodite/nix-binary-cache" ];
  services.nginx = {
    enable = true;
    appendHttpConfig =
      # nginx
      ''
        proxy_cache_path /mnt/aphrodite/nix-binary-cache levels=1:2 keys_zone=nix-binary-cache:100m max_size=5g inactive=30d use_temp_path=off;

        # Cache only success status codes; in particular we don't want to cache 404s.
        # See https://serverfault.com/a/690258/128321
        map $status $cache_header {
          200     "public";
          302     "public";
          default "no-cache";
        }
      '';

    virtualHosts."cache.nix" = {
      listen = [
        {
          addr = "192.168.100.4";
          port = 80;
          extraParameters = [
            "reuseport"
            "default_server"
          ];
        }
      ];
      locations."/" = {
        # TODO: serve a home page here
        #root = "/var/public-nix-cache";
        extraConfig =
          # nginx
          ''
            expires max;
            add_header Cache-Control $cache_header always;
            # Ask the upstream server if a file isn't available locally
            error_page 404 = @fallback;
            access_log /var/log/nginx/nix-binary-cache.log;
          '';
      };

      extraConfig =
        # nginx
        ''
          # Using a variable for the upstream endpoint to ensure that it is
          # resolved at runtime as opposed to once when the config file is loaded
          # and then cached forever (we don't want that):
          # see https://tenzer.dk/nginx-with-dynamic-upstreams/
          # This fixes errors like
          #   nginx: [emerg] host not found in upstream "upstream.example.com"
          # when the upstream host is not reachable for a short time when
          # nginx is started.
          resolver 192.168.100.2;
          set $upstream_endpoint http://cache.nixos.org;
        '';

      locations."@fallback" = {
        proxyPass = "$upstream_endpoint";
        extraConfig =
          # nginx

          ''
            proxy_cache nix-binary-cache;
            proxy_cache_valid  200 302  60d;
            expires max;
            add_header Cache-Control $cache_header always;
          '';
      };

      # We always want to copy cache.nixos.org's nix-cache-info file,
      # and ignore our own, because `nix-push` by default generates one
      # without `Priority` field, and thus that file by default has priority
      # 50 (compared to cache.nixos.org's `Priority: 40`), which will make
      # download clients prefer `cache.nixos.org` over our binary cache.
      locations."= /nix-cache-info" = {
        # Note: This is duplicated with the `@fallback` above,
        # would be nicer if we could redirect to the @fallback instead.
        proxyPass = "$upstream_endpoint";
        extraConfig =
          # nginx
          ''
            proxy_cache nix-binary-cache;
            proxy_cache_valid  200 302  60d;
            expires max;
            add_header Cache-Control $cache_header always;
          '';
      };
    };
  };
}
