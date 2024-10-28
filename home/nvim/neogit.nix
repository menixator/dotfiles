{ bleeding, pkgs, ... }:
{
  programs.nixvim.plugins.neogit = {
    enable = true;
    package = bleeding.legacyPackages.${pkgs.system}.vimPlugins.neogit;
    settings = {
      integrations.diffview = true;
    };
  };

}
