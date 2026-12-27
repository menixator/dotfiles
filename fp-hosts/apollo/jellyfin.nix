{
  flake.aspects.nixos.apollo.jellyfin =
    {
      pkgs,
      lib,
      config,
      self,
      nixpkgs-jellyfin,
      ...
    }:
    let
      fqdn = "jellyfin.${config.hush.secondarySLD}";
      relayFqdn = "sg.${fqdn}";
      relayPort = 8443;
      host = "127.0.0.1";
      # Can only be changed through UI.
      port = 8096;
      addr = "${host}:${toString port}";

      locations = {
        "/" = {
          proxyPass = "http://${addr}";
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
        "/socket" = {
          # Proxy Jellyfin Websockets traffic
          proxyPass = "http://${addr}";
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
        /*
          "/web/" = {
                proxyPass = "http://${addr}";
                extraConfig = ''
                  proxy_set_header Host $host;
                  proxy_set_header X-Real-IP $remote_addr;
                  proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                  proxy_set_header X-Forwarded-Proto $scheme;
                  proxy_set_header X-Forwarded-Protocol $scheme;
                  proxy_set_header X-Forwarded-Host $http_host;
                '';
              };
        */
      };

      serverConfig = ''
        client_max_body_size 20M;
        add_header X-XSS-Protection "1; mode=block";
        add_header X-Content-Type-Options "nosniff";
        add_header Strict-Transport-Security "max-age=31536000" always;
        ssl_stapling on;
        ssl_stapling_verify on;
        access_log /var/log/nginx/access.log;
        error_log /var/log/nginx/error.log;
      '';

    in
    {
      imports = [ "${self}/overlays/jellyfin.nix" ];

      nixpkgs.config.allowUnfree = true;

      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = true;
        }
        {
          fqdn = relayFqdn;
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
        inherit locations;
        extraConfig = serverConfig + ''
          set_real_ip_from 127.0.0.1;
          real_ip_header X-Forwarded-For;
        '';
      };

      services.nginx.virtualHosts."${relayFqdn}" = {
        listen = [
          {
            addr = config.hush.apollo.ip;
            port = relayPort;
            ssl = true;
            proxyProtocol = true;
          }
        ];
        onlySSL = true;
        useACMEHost = relayFqdn;
        inherit locations;
        extraConfig = serverConfig + ''
          set_real_ip_from ${config.hush.badalchemy.ip};
          real_ip_header proxy_protocol;
        '';
      };

      networking.firewall.extraInputRules = ''
        ip saddr ${config.hush.badalchemy.ip} tcp dport ${toString relayPort} accept
      '';

      boot.kernelPackages = pkgs.linuxPackages_latest;

      hardware.graphics = {
        enable = true;
        extraPackages = with pkgs; [
          intel-media-driver
          intel-ocl
          libva-vdpau-driver
          libvdpau-va-gl
          vpl-gpu-rt
          # OpenCL filter support (hardware tonemapping and subtitle burn-in)
          intel-compute-runtime
        ];
      };

      boot.initrd.kernelModules = [ "i915" ];

      # low power h/w acceleration
      boot.kernelParams = [ "i915.enable_guc=3" ];

      # install GuC/HuC firmware
      hardware.enableRedistributableFirmware = true;

      # no reason to be here
      hardware.cpu.intel.updateMicrocode = true;

      environment.variables = {
        LIBVA_DRIVER_NAME = "iHD";
        VDPAU_DRIVER = "va_gl";
        ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (
          with pkgs;
          [
            vpl-gpu-rt
          ]
        );
      };

      systemd.services.jellyfin.environment = {
        LIBVA_DRIVER_NAME = "iHD";
        VDPAU_DRIVER = "va_gl";
        ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (
          with pkgs;
          [
            vpl-gpu-rt
          ]
        );
      };

      systemd.services.jellyfin.serviceConfig = {
        # Needed so that the bindpath destination folder is not created in the host
        TemporaryFileSystem = "/mnt:mode=0775";
        BindPaths = [ "/mnt/data/overlays/media/merged:/mnt/rclone/media" ];
      };

      users.users.jellyfin.extraGroups = [ "media" ];
      users.users.jellyfin.uid = 999;

      sops.secrets."jfa/username" = {
        format = "yaml";
        sopsFile = "${self}/secrets/jfa-go.yaml";
      };
      sops.secrets."jfa/password" = {
        format = "yaml";
        sopsFile = "${self}/secrets/jfa-go.yaml";
      };
      # jfa-go login for Playback Intelligence, as one "username:password" line.
      sops.templates."playback-intelligence-jfa" = {
        content = "${config.sops.placeholder."jfa/username"}:${config.sops.placeholder."jfa/password"}";
        owner = "jellyfin";
        group = "jellyfin";
        mode = "0400";
      };

      services.jellyfin = {
        enable = true;
        package = nixpkgs-jellyfin.legacyPackages.${pkgs.stdenv.hostPlatform.system}.jellyfin;

        dataDir = "/var/lib/jellyfin";
        configDir = "/var/lib/jellyfin/config";
        logDir = "/var/lib/jellyfin/log";
        cacheDir = "/var/cache/jellyfin";
      };
    };
}
