{
  flake.aspects.nixos.badalchemy.configuration =
    # Edit this configuration file to define what should be installed on
    # your system.  Help is available in the configuration.nix(5) man page
    # and in the NixOS manual (accessible by running ‘nixos-help’).
    { pkgs, self, ... }:
    {
      imports = [
        self.aspects.nixos.common.user-fallenbagel
        self.aspects.nixos.badalchemy.hardware
        self.aspects.nixos.badalchemy.cloudflared
        self.aspects.nixos.badalchemy.talos
        self.aspects.nixos.badalchemy.firewall
        self.aspects.nixos.badalchemy.addressing
        self.aspects.nixos.badalchemy.headscale
        self.aspects.nixos.badalchemy.nginx
        self.aspects.nixos.badalchemy.crowdsec
        self.aspects.nixos.badalchemy.tailscale
      ];

      deploy.nodeConfig = {
        hostname = "badalchemy";
        remoteBuild = false;
        # Let badalchemy substitute cached paths from cache.nixos.org instead of
        # pushing the whole closure over a slow, flaky home upload; dropped copies
        # left stale `nix-store --serve --write` processes holding store locks.
        fastConnection = false;
      };

      boot.kernelPackages = pkgs.linuxPackages_latest;

      boot.kernelModules = [ "tcp_bbr" ];
      boot.kernel.sysctl = {
        "net.core.default_qdisc" = "fq";
        "net.ipv4.tcp_congestion_control" = "bbr";
      };

      services.journald.settings.Journal.SystemMaxUse = "500M";

      security.acme.defaults.dnsResolver = "1.1.1.1:53";

      # prioritize ipv4 over ipv6
      #https://weblog.lkiesow.de/20220311-make-linux-prefer-ipv4.html
      environment.etc."gai.conf".text = ''
        label  ::1/128       0
        label  ::/0          1
        label  2002::/16     2
        label ::/96          3
        label ::ffff:0:0/96  4
        # this is ipv4. It has lower priority than ipv6
        precedence ::/96          20
        # ipv6
        precedence  ::1/128       50
        precedence  2002::/16     30
        precedence  ::/0          40
        precedence ::ffff:0:0/96  100
      '';

      # Make secrets available
      sops.secrets."x/cert" = {
        format = "yaml";
        # can be also set per secret
        sopsFile = "${self}/secrets/x.yaml";
      };

      sops.secrets."x/key" = {
        format = "yaml";
        # can be also set per secret
        sopsFile = "${self}/secrets/x.yaml";
      };

      environment.systemPackages = with pkgs; [ ];

      # Use the GRUB 2 boot loader.
      boot.loader.grub.enable = true;
      boot.kernelParams = [ "console=ttyS0,19200n8" ];
      boot.loader.grub.extraConfig = ''
        serial --speed=19200 --unit=0 --word=8 --parity=no --stop=1;
        terminal_input serial;
        terminal_output serial;
      '';
      boot.loader.grub.forceInstall = true;
      boot.loader.grub.device = "nodev";
      boot.loader.timeout = 10;

      # boot.loader.grub.efiSupport = true;
      # boot.loader.grub.efiInstallAsRemovable = true;
      # boot.loader.efi.efiSysMountPoint = "/boot/efi";
      # Define on which hard drive you want to install Grub.
      # boot.loader.grub.device = "/dev/sda"; # or "nodev" for efi only

      networking.hostName = "badalchemy"; # Define your hostname.
      # Pick only one of the below networking options.
      # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
      # networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

      # Set your time zone.
      # time.timeZone = "Europe/Amsterdam";

      # Configure network proxy if necessary
      # networking.proxy.default = "http://user:password@proxy:port/";
      # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

      # Select internationalisation properties.
      # i18n.defaultLocale = "en_US.UTF-8";
      # console = {
      #   font = "Lat2-Terminus16";
      #   keyMap = "us";
      #   useXkbConfig = true; # use xkb.options in tty.
      # };

      # Enable the X11 windowing system.
      # services.xserver.enable = true;

      # Configure keymap in X11
      # services.xserver.xkb.layout = "us";
      # services.xserver.xkb.options = "eurosign:e,caps:escape";

      # Enable CUPS to print documents.
      # services.printing.enable = true;

      # Enable sound.
      # sound.enable = true;
      # hardware.pulseaudio.enable = true;

      # Enable touchpad support (enabled default in most desktopManager).
      # services.xserver.libinput.enable = true;

      # Define a user account. Don't forget to set a password with ‘passwd’.
      # users.users.alice = {
      #   isNormalUser = true;
      #   extraGroups = [ "wheel" ]; # Enable ‘sudo’ for the user.
      #   packages = with pkgs; [
      #     firefox
      #     tree
      #   ];
      # };

      # List packages installed in system profile. To search, run:
      # $ nix search wget
      # environment.systemPackages = with pkgs; [
      #   vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      #   wget
      # ];

      # Some programs need SUID wrappers, can be configured further or are
      # started in user sessions.
      # programs.mtr.enable = true;
      # programs.gnupg.agent = {
      #   enable = true;
      #   enableSSHSupport = true;
      # };

      # List services that you want to enable:

      # Enable the OpenSSH daemon.

      services.openssh = {
        enable = true;
        openFirewall = false;
      };

      networking.firewall = {
        interfaces.eth.allowedTCPPorts = [ 22 ];
        trustedInterfaces = [ "lo" ];
      };

      # Open ports in the firewall.
      # networking.firewall.allowedTCPPorts = [ ... ];
      # networking.firewall.allowedUDPPorts = [ ... ];
      # Or disable the firewall altogether.
      # networking.firewall.enable = false;

      # Copy the NixOS configuration file and link it from the resulting system
      # (/run/current-system/configuration.nix). This is useful in case you
      # accidentally delete configuration.nix.
      # system.copySystemConfiguration = true;

      # This option defines the first version of NixOS you have installed on this particular machine,
      # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
      #
      # Most users should NEVER change this value after the initial install, for any reason,
      # even if you've upgraded your system to a new NixOS release.
      #
      # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
      # so changing it will NOT upgrade your system.
      #
      # This value being lower than the current NixOS release does NOT mean your system is
      # out of date, out of support, or vulnerable.
      #
      # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
      # and migrated your data accordingly.
      #
      # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
    };
}
