{
  config,
  pkgs,
  nixpkgs,
  lib,
  ...
}:
{
  services.xserver = {
    enable = true;
    autorun = true;
    modules = [ pkgs.xorg.xf86videofbdev ];
    videoDrivers = [ "hyperv_fb" ];

    displayManager.sddm.enable = true;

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

  services.xrdp.enable = true;
  services.xrdp.openFirewall = true;
  services.xrdp.defaultWindowManager = "startx";

  services.xrdp.config = {
    xrdp = {
      globals = {
        fork = true;
        port = 3389;
        useVsock = false;
        tcpNoDelay = true;
        tcpKeepAlive = true;
        securityLayer = "negotiate";
        cryptLevel = "high";
        rsaKeysIniPath = "/run/xrdp/rsakeys.ini";
        sslProtocols = [
          "TLSv1.2"
          "TLSv1.3"
        ];
        autorun = "";

        allowChannels = true;
        allowMultipleMonitors = true;
        bitmapCompression = true;
        bulkCompression = true;

        maxBitsPerPixel = 32;
        newCursors = true;
        useFastPath = "both";

        blue = "009cb5";
        grey = "dedede";
      };

      channels = {
        clipboardRedirection = true;
        soundRedirection = true;
        rail = true;
        additionalDynamicVirtualChannels = true;
      };

      logging = {
        logFile = "/dev/null";
        logLevel = "info";
        enableSyslog = false;
        enableConsole = true;
        consoleLevel = "info";
        enableProcessId = false;
      };

      connections.Xorg = {
        name = "Xorg";
        lib = "libxup.so";
        username = "ask";
        password = "ask";
        ip = "127.0.0.1";
        port = -1;
        code = 20;
      };
    };

    sessionManager = {
      globals = {
        listenAddress = "127.0.0.1";
        listenPort = 3350;
        enableUserWindowManager = true;
        userWindowManager = "startwm.sh";
        defaultWindowManager = "startwm.sh";
        reconnectScript = "reconnectwm.sh";
      };

      security = {
        allowRootLogin = false;
        maxLoginRetry = 4;
        terminalServerUsers = "tsusers";
        terminalServerAdmins = "tsadmins";
        alwaysGroupCheck = false;
        restrictOutboundClipboard = "none";
        restrictInboundClipboard = "none";
      };
      sessions = {
        x11DisplayOffset = 10;
        maxSessions = 50;
        killDisconnected = false;
        disconnectedTimeLimit = 0;
        idleTimeLimit = 0;
        policy = "Default";
      };
      logging = {
        logFile = "/dev/null";
        logLevel = "info";
        enableSyslog = false;
        enableConsole = true;
        consoleLevel = "info";
        enableProcessId = false;
      };

      environment = {
        LANG = config.i18n.defaultLocale;
        LOCALE_ARCHIVE = "${config.i18n.glibcLocales}/lib/locale/locale-archive";
      };

      channelServer = {
        fuseMountName = ".thinclient_drives";
        filePermissions = "077";
        enableFuseMount = true;

        logging = {
          logFile = "/dev/null";
          logLevel = "info";
          enableSyslog = false;
          enableConsole = true;
          consoleLevel = "info";
          enableProcessId = false;
        };
      };

      xorg =
        let
          xorgxrdp = pkgs.stdenv.mkDerivation rec {
            pname = "xorgxrdp";
            version = "0.9.19";

            src = pkgs.fetchFromGitHub {
              owner = "neutrinolabs";
              repo = "xorgxrdp";
              rev = "v${version}";
              hash = "sha256-WI1KyJDQkmNHwweZMbNd2KUfawaieoGMDMQfeD12cZs=";
            };

            nativeBuildInputs = with pkgs; [
              pkg-config
              autoconf
              automake
              which
              libtool
              nasm
            ];

            buildInputs = with pkgs; [ xorg.xorgserver ];

            postPatch = ''
              # patch from Debian, allows to run xrdp daemon under unprivileged user
              substituteInPlace module/rdpClientCon.c \
                --replace 'g_sck_listen(dev->listen_sck);' 'g_sck_listen(dev->listen_sck); g_chmod_hex(dev->uds_data, 0x0660);'

              substituteInPlace configure.ac \
                --replace 'moduledir=`pkg-config xorg-server --variable=moduledir`' "moduledir=$out/lib/xorg/modules" \
                --replace 'sysconfdir="/etc"' "sysconfdir=$out/etc"
            '';

            preConfigure = "./bootstrap";

            configureFlags = with pkgs; [ "XRDP_CFLAGS=-I${xrdp.src}/common" ];

            enableParallelBuilding = true;
          };
        in
        with pkgs;
        [
          "${xorg.xorgserver}/bin/Xorg"
          "-modulepath"
          "${xorgxrdp}/lib/xorg/modules,${xorg.xorgserver}/lib/xorg/modules"
          "-config"
          "${xorgxrdp}/etc/X11/xrdp/xorg.conf"
          "-noreset"
          "-nolisten"
          "tcp"
          "-logfile"
          ".xorgxrdp.%s.log"
        ];
    };
  };

  # Configure keymap in X11
  services.xserver.layout = "us";
}
