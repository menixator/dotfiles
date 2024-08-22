{ pkgs, ... }:
{
  home.packages =
    with pkgs;
    let
      caskaydia-cove-nerd-font = nerdfonts.override {
        fonts = [
          "CascadiaCode"
          "FiraCode"
          "JetBrainsMono"
        ];
      };
    in
    [ caskaydia-cove-nerd-font ];

  programs.kitty = {
    enable = true;
    font = {
      name = "CaskaydiaCove Nerd Font";
      size = 15;
    };
    settings = {
      #symbol_map = "U+2571 FiraCode Nerd Font Mono Med";
      disable_ligatures = "cursor";
      enable_audio_bell = "no";
      include = "${pkgs.vimPlugins.tokyonight-nvim}/extras/kitty/tokyonight_storm.conf";
    };
  };
}
