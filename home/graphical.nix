{ config, lib, pkgs, import', self, ... }: {
  imports =
    [
      (import' /overlays/jellyfin-media-player.nix)
    ];


  home.packages = with pkgs;

    let
      caskaydia-cove-nerd-font =
        nerdfonts.override { fonts = [ "CascadiaCode" ]; };

    in
    [

      # clipboard access
      xclip

      # fonts
      caskaydia-cove-nerd-font
      noto-fonts-monochrome-emoji
      spotify-tui
      firefox
      telegram-desktop
      jellyfin-media-player
      slack
      mpv
      (pkgs.callPackage (import' /pkgs/wstunnel.nix) {}) 
    ];

  services.spotifyd.enable = true;
  services.spotifyd.settings = {
    device_name = "athena";
    device = "default";
  };
  fonts.fontconfig.enable = true;

  programs.kitty = {
    enable = true;
    font = {
      name = "CaskaydiaCove Nerd Font";
      size = 15;
    };
    settings = {
      disable_ligatures = "cursor";
      enable_audio_bell = "no";
      include =
        "${pkgs.vimPlugins.tokyonight-nvim}/extras/kitty/tokyonight_storm.conf";
    };
  };
}
