{
  config,
  lib,
  pkgs,
  ...
}: {
  # enable xdg base directories
  # this just adds a bunch of XDG_* variables to the environment and creates the directories as well.
  xdg = {
    enable = true;

    userDirs = {
      enable = true;
      createDirectories = true;

      # Setting the xdg dirs to use lowercase names.
      desktop = "$HOME/desktop";
      documents = "$HOME/documents";
      download = "$HOME/download";
      music = "$HOME/music";
      pictures = "$HOME/pictures";
      publicShare = "$HOME/public";
      templates = "$HOME/templates";
      videos = "$HOME/videos";
    };
  };
}
