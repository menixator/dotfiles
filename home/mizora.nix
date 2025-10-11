{
  pkgs,
  self,
  ...
}:

let
  inherit (pkgs.kdePackages) breeze;
in
{
  imports = [
    ./librewolf.nix
    ./hyprland.nix
  ];

  home.packages = with pkgs; [
    jellyfin-media-player
    _64gram
    wl-clipboard
    (pkgs.callPackage "${self}/pkgs/json-to-nix/json-to-nix.nix" { })
    claude-code
  ];

  programs.mpv.enable = true;

  programs.obs-studio.enable = true;

  programs.firefox.enable = true;
  programs.wofi.enable = true;

  programs.tmux =

    let
      tmux-tokyonight-storm = pkgs.tmuxPlugins.mkTmuxPlugin {
        pluginName = "tokyonight_storm";
        inherit (pkgs.vimPlugins.tokyonight-nvim) version;
        src = "${pkgs.vimPlugins.tokyonight-nvim}/extras/tmux";
      };
    in
    {
      enable = true;
      shell = "${pkgs.fish}/bin/fish";
      plugins = [ ];

      keyMode = "vi";
      mouse = true;
      newSession = true;

      extraConfig = ''
        source-file ${tmux-tokyonight-storm}/share/tmux-plugins/tokyonight_storm/tokyonight_storm.tmux
      '';

    };
  programs.fzf.tmux.enableShellIntegration = true;

  home.pointerCursor = {
    gtk.enable = true;
    x11.enable = true;
    package = breeze;
    name = "breeze_cursors";
    size = 16;
  };
  dconf = {
    settings = {
      "org/gnome/desktop/interface" = {
        gtk-theme = "Breeze";
        color-scheme = "prefer-dark";
      };
    };
  };

  gtk = {
    enable = true;
    theme = {
      name = "Breeze";
      package = breeze;
    };
  };

  qt = {
    enable = true;
    platformTheme.name = "Breeze";
    style = {
      name = "Breeze";
      package = breeze;
    };
  };

}
