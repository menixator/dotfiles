{
  flake.aspects.home.mizora.configuration =
    {
      pkgs,
      self,
      config,
      inputs',
      ...
    }:

    let
      inherit (pkgs.kdePackages) breeze;
    in
    {
      imports = [
        self.aspects.home.common.librewolf
        self.aspects.home.common.hyprland
        self.aspects.home.common.librewolf-hwaccel
      ];

      # there is also __GL_SHADER_DISK_CACHE_SKIP_CLEANUP

      # nvidia cache max size
      home.sessionVariables.__GL_SHADER_DISK_CACHE_SIZE =
        let
          gbToBytes = gb: gb * 1024 * 1024 * 1024;
        in
        gbToBytes 100;

      home.packages = with pkgs; [
        inputs'.exiled-exchange-2.packages.default
        inputs'.pob-redux.packages.default
        #jellyfin-media-player
        _64gram
        wl-clipboard
        json-to-nix
        claude-code
        wireshark
        httptoolkit
        # kde utilties
        # kquitapp6 plasmashell && kstart plasmashell
        kdePackages.kdbusaddons
      ];

      programs.mpv.enable = true;

      programs.obs-studio.enable = true;

      programs.firefox.enable = true;
      programs.firefox.configPath = "${config.xdg.configHome}/mozilla/firefox";
      programs.wofi.enable = true;

      programs.tmux =

        {
          enable = true;
          shell = "${pkgs.fish}/bin/fish";
          plugins = [ ];

          keyMode = "vi";
          mouse = true;
          newSession = false;

          extraConfig =
            #tmux
            ''
              # Alt-Enter to open a new window
              bind-key -n M-Enter new-window
              bind-key -n M-l next-window
              bind-key -n M-h previous-window

              bind-key -n M-j switch-client -p
              bind-key -n M-k switch-client -n

              bind-key -n M-j switch-client -p
              bind-key -n M-k switch-client -n
              bind-key -n M-H swap-window -t -1
              bind-key -n M-L swap-window -t +1

              bind-key -T copy-mode-vi y send-keys -X copy-pipe-and-cancel
              bind-key -n M-r source-file ~/.config/tmux/tmux.conf

              # excluding - from the default word-separators
              set-option -g word-separators ' @\"=()[]:'

              set -g escape-time 0

              # Use emacs style keys in the command prompt.
              # https://github.com/tmux/tmux/issues/2426
              # Without enabling this escape doesn't seem to work in the command prompt
              set-option -g status-keys emacs
              set -g monitor-activity on
              set -g activity-action other
              set -g bell-action other

              set -g @dim_white "#3b4261"
              set -g @blue_color "#7aa2f7"
              set -g @bg_color "#24283B"
              set -g @comment_color "#565f89"

              set -g mode-style "fg=#{@blue_color},bg=#{@dim_white}"

              set -g message-command-style "fg=#{@blue_color},bg=#{@dim_white}"

              set -g pane-border-style "fg=#{@dim_white}"
              set -g pane-active-border-style "fg=#{@blue_color}"

              set -g status "on"
              set -g status-justify "absolute-centre"

              set -g status-style "fg=#{@comment_color},bg=#{@bg_color}"

              set -g status-right-length "100"
              set -g status-right-style NONE
              set -g status-right ""

              set -g status-left-length "100"
              set -g status-left-style "fg=#{@comment_color}"
              set -g status-left " #S "

              set -g window-status-activity-style "underscore,fg=#{@comment_color},bg=#{@bg_color}"
              set -g window-status-separator " "

              set -g window-status-format " #W #{p1:window_flags} "
              set -g window-status-style "NONE,fg=#{@comment_color},bg=#{@bg_color}"

              set -g window-status-current-format " #W #{p1:window_flags} "
              set -g window-status-current-style "bg=#{@dim_white},fg=white"

              # set the background for the command prompt
              set -g message-style "bg=#{@bg_color},fg=white"
            '';

        };

      home.pointerCursor = {
        enable = true;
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
      gtk.gtk4.theme = {
        name = "Breeze";
        package = breeze;
      };

      qt = {
        enable = true;
        platformTheme.name = "Breeze";
        style = {
          name = "Breeze";
          package = breeze;
        };
      };

    };
}
