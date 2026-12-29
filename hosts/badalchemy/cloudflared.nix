{
  flake.aspects.nixos.badalchemy.cloudflared =
    {
      pkgs,
      self,
      config,
      ...
    }:
    {
      sops.secrets."cloudflared/badalchemy_token" = {
        format = "yaml";
        sopsFile = "${self}/secrets/cloudflared.yaml";
      };
      systemd.services.cloudflared = {
        description = "cloudflared";
        wantedBy = [
          "multi-user.target"
          "nss-lookup.target"
        ];
        after = [ "nss-lookup.target" ];
        path = [ pkgs.cloudflared ];
        script = ''

          TOKEN=$(cat ${config.sops.secrets."cloudflared/badalchemy_token".path})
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
