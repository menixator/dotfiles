{
  flake.aspects.home.common.xorg-utils =
    {
      pkgs,
      lib,
      meta,
      ...
    }:
    lib.mkIf meta.isGraphical { home.packages = with pkgs; [ xclip ]; };
}
