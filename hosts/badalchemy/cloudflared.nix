{ pkgs, ... }: {
  sops.secrets."cloudflared/badalchemy_token" = {
    format = "yaml";
    sopsFile = ../../secrets/cloudflared.yaml;
  };
  systemd.services.cloudflared = {
    description = "cloudflared";
    after = [ "jellyfin.service" "network.target" ];
    path = [ pkgs.cloudflared ];
    script = ''
      TOKEN=$(cat /run/secrets/cloudflared/badalchemy_token)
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
