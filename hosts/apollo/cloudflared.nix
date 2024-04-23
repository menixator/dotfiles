{ pkgs, inputs, ... }: {
  sops.secrets."cloudflared/apollo_token" = {
    format = "yaml";
    sopsFile = ../../secrets/cloudflared.yaml;
  };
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
        TOKEN=$(cat /run/secrets/cloudflared/apollo_token)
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
