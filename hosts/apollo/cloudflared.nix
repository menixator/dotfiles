{
  flake.aspects.nixos.apollo.cloudflared =
    {
      pkgs,
      self,
      config,
      ...
    }:
    {
      sops.secrets."cloudflared/apollo_token" = {
        format = "yaml";
        sopsFile = "${self}/secrets/cloudflared.yaml";
      };

      services.nginx.ext.mapCloudflareIps = true;

      # FIXME: run after DNS is working ONLY
      # otherwise this service will fail
      systemd.services.cloudflared = {
        description = "cloudflared";
        wantedBy = [
          "multi-user.target"
          "nss-lookup.target"
        ];
        after = [ "nss-lookup.target" ];
        path = [ pkgs.cloudflared ];
        # FIXME:
        # do this properly
        # https://github.com/cloudflare/cloudflared/issues/645
        script = ''
          TOKEN=$(cat ${config.sops.secrets."cloudflared/apollo_token".path})
          cloudflared --no-autoupdate tunnel run --token $TOKEN
        '';
        serviceConfig = {
          Type = "simple";
          TimeoutStartSec = 0;
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
