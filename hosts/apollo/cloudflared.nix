{ pkgs, inputs, self, config, ... }: {
  sops.secrets."cloudflared/apollo_token" = {
    format = "yaml";
    sopsFile = "${self}/secrets/cloudflared.yaml";
  };

  services.nginx.ext.mapCloudflareIps = true;

  systemd.services.cloudflared =
    let
      pkgs = import inputs.nixpkgs-unstable {
        system = "x86_64-linux";
      };
      cloudflared = pkgs.cloudflared;
    in
    {
      description = "cloudflared";
      after = [ "jellyfin.service" "network.target" ];
      path = [ cloudflared ];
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
      wantedBy = [ "multi-user.target" ];
    };
}
