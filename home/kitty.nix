{
  pkgs,
  lib,
  meta,
  ...
}:
{
  home.packages =
    with pkgs;
    let
      caskaydia-cove-nerd-font = nerdfonts.override { fonts = [ "CascadiaCode" ]; };
    in
    [ caskaydia-cove-nerd-font ];

  programs.kitty = {
    enable = true;
    font = {
      name = "CaskaydiaCove Nerd Font";
      size = 15;
    };
    settings = {
      disable_ligatures = "cursor";
      enable_audio_bell = "no";
      include = "${pkgs.vimPlugins.tokyonight-nvim}/extras/kitty/tokyonight_storm.conf";
    };
  };
}
