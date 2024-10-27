{ pkgs, ... }:
{
  programs.nixvim.plugins.neogit = {
    enable = true;
    package = pkgs.vimPlugins.neogit.overrideAttrs (_old: {
      src = pkgs.fetchFromGitHub {
        owner = "neogitorg";
        repo = "neogit";
        rev = "master";
        hash = "sha256-QZ/SyMAapw2Y9p9AmV2P1jGqQ/+8iUYK7Y0hrknz5UQ=";
      };
    });

    settings = {
      integrations.diffview = true;
    };
  };

}
