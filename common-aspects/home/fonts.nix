{
  flake.aspects.home.common.fonts =
    {
      lib,
      pkgs,
      meta,
      ...
    }:
    lib.mkIf meta.isGraphical {
      home.packages = with pkgs; [
        xclip
        noto-fonts-monochrome-emoji
      ];
      fonts.fontconfig.enable = true;
    };
}
