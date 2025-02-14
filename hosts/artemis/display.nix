{
  pkgs,
  ...
}:
{
  services.xserver = {
    enable = true;
    autorun = true;
    modules = [ ];
    videoDrivers = [ "hyperv_fb" ];

    displayManager.startx.enable = true;
    desktopManager.xterm.enable = false;
    desktopManager.plasma5.enable = true;

    windowManager.i3 = {
      enable = true;
      extraPackages = with pkgs; [
        dmenu
        i3status
        i3lock
        i3blocks
        feh
      ];
    };
  };

  users.users.menixator = {
    extraGroups = [
      "tty"
      "video"
    ];
  };
  services.displayManager.sddm.enable = true;

  services.xrdp.enable = true;
  services.xrdp.openFirewall = true;
  services.xrdp.defaultWindowManager = "${pkgs.i3}/bin/i3";

  # Configure keymap in X11
  services.xserver.xkb.layout = "us";
}
