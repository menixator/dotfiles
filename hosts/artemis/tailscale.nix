{ config, self, ... }:
{

  sops.secrets."tailscale/auth_key" = {
    format = "yaml";
    sopsFile = "${self}/secrets/tailscale.yaml";
  };

  services.tailscale = {
    enable = true;
    authKeyFile = config.sops.secrets."tailscale/auth_key".path;
  };
}
