{
  pkgs,
  ...
}:
{
  services.xserver = {
    enable = true;
    autorun = true;
    modules = [ pkgs.xorg.xf86videofbdev ];
    videoDrivers = [ "hyperv_fb" ];

    displayManager.startx.enable = true;

    desktopManager.xterm.enable = false;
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

  services.displayManager.sddm.enable = true;

  services.xrdp.enable = true;
  services.xrdp.openFirewall = true;
  services.xrdp.defaultWindowManager = "startx";

  # Configure keymap in X11
  services.xserver.xkb.layout = "us";
}
