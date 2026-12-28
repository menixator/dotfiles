{
  flake.aspects.nixos.common.nixd-gh-access-token =
    { config, self, ... }:
    {
      sops.secrets."menixator-gh-access-token" = {
        format = "binary";
        sopsFile = "${self}/secrets/menixator/gh-access-token";
      };

      sops.templates."nix-access-tokens.conf" = {
        content = ''
          access-tokens = github.com=${config.sops.placeholder.menixator-gh-access-token}
        '';
        mode = "0440";
        group = "root";
      };

      nix.extraOptions = ''
        !include ${config.sops.templates."nix-access-tokens.conf".path}
      '';
    };
}
