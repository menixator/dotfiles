{ pkgs, ... }:
{
  programs.nixvim.plugins.neogit = {
    enable = true;
    package = pkgs.vimPlugins.neogit.overrideAttrs (_old: {
      src = pkgs.fetchFromGitHub {
        owner = "neogitorg";
        repo = "neogit";
        rev = "master";
        hash = "sha256-MgaDO0QonDoSkfZZJZvttHWPW54rBOmC/QEl80C8Jso=";
      };
    });

    settings = {
      integrations.diffview = true;
    };
  };

}
