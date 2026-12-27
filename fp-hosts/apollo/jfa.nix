{
  flake.aspects.nixos.apollo.jfa =

    {
      config,
      lib,
      self,
      pkgs,
      jellyfin-account-manager,
      ...
    }:
    let
      fqdn = "accounts.${config.hush.secondarySLD}";
      host = "127.0.0.1";
      # Can only be changed through UI.
      port = 8056;
      addr = "${host}:${toString port}";
      dataDir = "/mnt/data/config/jfa-go";
      secret = key: config.sops.secrets."jam/${key}".path;
    in
    {
      # jfa-go
      /*
        virtualisation.oci-containers.containers."jfa" = {
          image = "hrfee/jfa-go";
          extraOptions = [
            "--ip=10.88.0.3"
            "--add-host=host.docker.internal:127.0.0.1"
          ];
          volumes = [
            "/mnt/data/config/jfa:/data"
            "/mnt/data/config/jellyfin:/jf"
            "/etc/localtime:/etc/localtime:ro"
          ];
          ports = [ "${addr}:${toString port}" ];
        };

        systemd.services."podman-jfa".aliases = [ "jfa.service" ];
      */
      imports = [
        "${self}/modules/jfa-go.nix"
        jellyfin-account-manager.nixosModules.default
      ];

      # Off but still installed until cleanup, so a rollback is a generation switch.
      services.jfa-go = {
        enable = false;
        package = pkgs.callPackage (import "${self}/pkgs/jfa-go.nix") { };
        inherit port;
        inherit host;
        inherit dataDir;
      };
      # The module only declares these while enabled, and its data folder stays theirs.
      users.users.jfa-go = {
        group = "jfa-go";
        isSystemUser = true;
      };
      users.groups.jfa-go = { };

      sops.secrets =
        lib.genAttrs
          (map (k: "jam/${k}") [
            "jellyfin_api"
            "bot_token"
            "bot_api"
            "bot_api_hash"
            "owner"
            "resend_api"
            "resend_secret"
            "seerr_api"
            "resend_domain"
            "peer_key"
            "sync_key"
          ])
          (_: {
            format = "yaml";
            sopsFile = "${self}/secrets/jam.yaml";
          });

      services.jellyfin-account-manager = {
        enable = true;
        inherit host port;
        publicUrl = "https://${fqdn}";
        timeZone = "Indian/Maldives";
        dryRun = false;
        jellyfin = {
          url = "http://127.0.0.1:8096";
          publicUrl = "https://jellyfin.${config.hush.secondarySLD}";
          apiKeyFile = secret "jellyfin_api";
        };
        adminsFile = secret "owner";
        telegram = {
          botTokenFile = secret "bot_token";
          apiIdFile = secret "bot_api";
          apiHashFile = secret "bot_api_hash";
        };
        email = {
          port = 587;
          security = "starttls";
          fromFile = secret "resend_domain";
          usernameFile = pkgs.writeText "smtp-username" "resend";
          passwordFile = secret "resend_api";
          webhookSecretFile = secret "resend_secret";
        };
        seerr = {
          url = "http://127.0.0.1:5055";
          apiKeyFile = secret "seerr_api";
        };
        relay = {
          url = "tcp://100.64.0.3:29746";
          tokenFile = secret "peer_key";
        };
        sync = {
          url = "tcp://100.64.0.3:29747";
          tokenFile = secret "sync_key";
        };
      };

      security.acme.secondaryEntries = [
        {
          inherit fqdn;
          publicized = true;
        }
      ];

      services.nginx.virtualHosts."${fqdn}" = {
        listenAddresses = [
          config.hush.apollo.ip
          host
        ];

        forceSSL = true;
        useACMEHost = fqdn;

        locations."/" = {
          proxyPass = "http://${addr}";
          extraConfig = ''
            http2_push_preload on;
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
