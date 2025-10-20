{ self, ... }:
{
  imports = [ "${self}/overlays/ulogd.nix" ];
  services.ulogd = {
    enable = true;
  };
}
