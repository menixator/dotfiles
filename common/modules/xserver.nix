{ config, lib, pkgs, ... }:
with lib;
let cfg = config.programs.xserver;
in {
  options = {
    programs.xserver = {
      enable = mkEnableOption "xserver";

      debug = mkEnableOption "log errors";

      errfilePath = mkOption {
        type = types.str;
        default = ".xsession-errors";
        description = ''
          
                    
                              Path, relative to <envar>HOME</envar>, for X session log/error.
        '';
      };

    };
  };
  config = mkIf cfg.enable {
    home.file.".xserverrc".source = pkgs.writeShellScript "xserverrc" ''
      
            
                  exec ${pkgs.xorg.xorgserver}/bin/X -configdir ${config.home.profileDirectory}/share/X11/xorg.conf.d "$@" vt$XDG_VTNR
    '';

    home.file.".xinitrc".text = ''
      
            
            
                # setting up the user's dbus daemon
                if test -z "$DBUS_SESSION_BUS_ADDRESS"; then
                  eval $(dbus-launch --exit-with-session --sh-syntax)
                fi
            
                systemctl --user import-environment DISPLAY XAUTHORITY
            
                if command -v dbus-update-activation-environment >/dev/null 2>&1; then
                  dbus-update-activation-environment DISPLAY XAUTHORITY
                fi
            
                  . "${config.home.homeDirectory}/${config.xsession.scriptPath}"
            
                  exit 0
    '';

    #set -e
    #''
    #+ (optionalString cfg.debug ''
    #exec >>"${config.home.homeDirectory}/${cfg.errfilePath}" 2>&1
    #'')
    #+
    #''
    #set +e
    #. "${config.home.homeDirectory}/${config.xsession.scriptPath}"
    #set -e

    home.sessionVariables.LIBGL_DRIVERS_PATH = "${pkgs.mesa_drivers}/lib/dri/";

    home.packages = with pkgs; [
      xorg.xorgserver
      xorg.xf86inputlibinput
      xorg.xf86videofbdev
      xorg.xf86videovesa
      xorg.xinit
      xorg.xauth
      xorg.xkill
      xorg.xrandr
      xorg.xrdb
      xorg.xsetroot
      xterm
      (pkgs.writeTextFile {
        name = "xorg-conf-module-paths.conf";
        destination = "/share/X11/xorg.conf.d/00-module-paths.conf";
        text = ''
          
                    
                              Section "Files"
                                ModulePath "${config.home.profileDirectory}/lib/xorg/modules/"
                                FontPath "${config.home.profileDirectory}/share/fonts/"
                                FontPath "${config.home.profileDirectory}/lib/X11/fonts/"
                              EndSection
        '';
      })
    ];
  };
}
