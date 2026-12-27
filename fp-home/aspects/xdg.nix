{
  flake.aspects.home.common.xdg =
    {
      config,
      lib,
      meta,
      ...
    }:
    {
      # enable xdg base directories
      # this just adds a bunch of XDG_* variables to the environment and creates the directories as well.

      xdg = {
        enable = true;

        userDirs =
          let
            home = config.home.homeDirectory;
          in
          {
            # only create/manage if it is a graphical unit userDirs
            enable = lib.mkIf meta.isGraphical true;
            createDirectories = true;

            setSessionVariables = true;

            # Setting the xdg dirs to use lowercase names.
            desktop = "${home}/desktop";
            documents = "${home}/documents";
            download = "${home}/download";
            music = "${home}/music";
            pictures = "${home}/pictures";
            publicShare = "${home}/public";
            templates = "${home}/templates";
            videos = "${home}/videos";
          };
      };
    };
}
