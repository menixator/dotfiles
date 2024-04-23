# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, self, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    #./hardware-accel.nix
    #./jellyfin.nix
    ./hardware-configuration.nix
    "${self}/modules/system76.nix"
  ];

  boot.loader.systemd-boot.consoleMode = "max";

  # nixified.ai
  nix.settings.trusted-substituters = [ "https://ai.cachix.org" ];
  nix.settings.trusted-public-keys =
    [ "ai.cachix.org-1:N9dzRK+alWwoKXQlnn0H6aUx0lU/mspIoz8hMvGvbbc=" ];

  # mkcert CA
  security.pki.certificates = [
    ''
      -----BEGIN CERTIFICATE-----
      MIIErTCCAxWgAwIBAgIQPV442Q6TWeDQ18ajBwe2oDANBgkqhkiG9w0BAQsFADBv
      MR4wHAYDVQQKExVta2NlcnQgZGV2ZWxvcG1lbnQgQ0ExIjAgBgNVBAsMGW1lbml4
      YXRvckBhdGhlbmEgKG1pbGphdSkxKTAnBgNVBAMMIG1rY2VydCBtZW5peGF0b3JA
      YXRoZW5hIChtaWxqYXUpMB4XDTI0MDIyMDEyMDE1OFoXDTM0MDIyMDEyMDE1OFow
      bzEeMBwGA1UEChMVbWtjZXJ0IGRldmVsb3BtZW50IENBMSIwIAYDVQQLDBltZW5p
      eGF0b3JAYXRoZW5hIChtaWxqYXUpMSkwJwYDVQQDDCBta2NlcnQgbWVuaXhhdG9y
      QGF0aGVuYSAobWlsamF1KTCCAaIwDQYJKoZIhvcNAQEBBQADggGPADCCAYoCggGB
      ALzr0mEWPGmL6vSkHiKQSOROe4vBJcPM7D07bH0Mu7S4tVCbGfzlPRwGJXcLP/se
      6csSN2i4/It6JN0F0Ycu6nj7x9JggYyE2Nz8/xJs0+dr/cUKNrZXEUWPtEQrw8Jq
      OJJcajcRWmk+ctnT/nSvJhThGQrkDg3EG4HiCbSGScUOIpuUfBUMSOOR8yw9rgUv
      NEGpTsaRkh/saQFM6ykHBfMlkqFmK0pckOuIOuPelmd+EXagW7pc4A3Uc9pZ+mYH
      v1/ejyyVdiV3aMQIeSuliKv9ICbmiyoar6w/n3oC/RsT00Ph+TYpBtYeWQBPxLtR
      4Ikd+epM2/NupeEEylBwJ6z0qt8KLA26R6nvHZspGugBRWJ6LuOWZ2BKbhQJb6wa
      RMgaUPZwz6HY20gFM6c+uF/nfhR6aOyj7laXGDHuCF6QgizYlx2FgXGeCrEvsKp8
      ZUqcwlVyvE3X0TxpOSQT96MFUL9w1iJcTRBdeaYPOXQ9CtNym95fV3+QJDvhMIA6
      owIDAQABo0UwQzAOBgNVHQ8BAf8EBAMCAgQwEgYDVR0TAQH/BAgwBgEB/wIBADAd
      BgNVHQ4EFgQUgczuxGJ4T95WqJN1nNH+4udDpJEwDQYJKoZIhvcNAQELBQADggGB
      AGcMD867SF7lFwvDLJCpuTK1sTRrBMln9kPGc8p0OalSuKw8HTUjZEtC23J4KR+J
      u9kYJvPtZJvdBq0Fp0ot7IrxMX+6TpbIYaQIAzpO8lgP7Kh3YygbzhNIg2eLFAPL
      yFZ8DjBdXUy0AJz9ifRErGen1k6ysuTPY81oS6vmEwrLvRnh4vpnYK5st9v1yoO3
      lFVON4/JHSR0deIzupmw3odJljrl7Q0sTx/wSRKOUq6IFCPKK18Z7WbTGLyzVDoA
      akNcgOeLUstzjlc8FxTEBjg61wP1z4030F8cgiJvml+4jP/6jMgwt4kuN2oxRl5i
      XfrLiJPnZLoIfpvdO553+qeqijz/iatmIgks06UGXQiEDCImq5hn93ar+p2w3atI
      zN+ybIbEqwZvZFosJnu1ma8EL8zc4cw4oNcA5E3LJ+2mY4VRaSZi29X/reLW7Axj
      t1UqQ7c3M4kCKPznHzCw7xZ7JQ3TWmqc3lVpubFG5K2hZaPk2kBZAB41+gbzO2Cm
      zA==
      -----END CERTIFICATE-----
    ''
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  hardware.system76.enableAll = true;

  #https://rbf.dev/blog/2020/05/custom-nixos-build-for-raspberry-pis/
  nix.extraOptions = ''
    extra-platforms = aarch64-linux
  '';
  # can emulate aarch64-linux
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  networking.hostName = "athena"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Indian/Maldives";

  hardware.bluetooth.enable = true;
  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
  #services.xserver.displayManager.sddm.enable = true;
  #services.xserver.desktopManager.plasma5.enable = true;

  # Configure keymap in X11
  services.xserver = {
    layout = "us";
    xkbVariant = "";

    desktopManager.plasma5.enable = true;
    displayManager.sddm.enable = true;
  };

  # use correct resolution of connected monitor
  #services.xserver.displayManager.sddm.setupScript = ''

  #  # Xsetup - run as root before the login dialog appears

  #  echo dual >> /tmp/sddm_randr.dbg" resp. "echo single >> /tmp/sddm_randr.dbg

  #  intern=eDP-1-1
  #  mon1=HDMI-0

  #  if xrandr | grep "$mon1 connected"; then
  #          xrandr --output "$mon1" --primary --mode 1600x900 --output "$intern" --left-of "$mon1" --mode "$(xrandr | grep 'HDMI-0' | awk -s '{print $4}' | awk -F '+' -s '{print $1}')"
  #  else
  #          xrandr --output "$intern" --mode 1920x1080
  #  fi
  #'';

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  sound.enable = true;
  hardware.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.menixator = {
    isNormalUser = true;
    description = "miljau";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [ ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  #services.xserver.videoDrivers = [ "nvidia" ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs;
    [
      #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      #  wget
    ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;
  networking.nat.enable = true;
  networking.nat.forwardPorts = [{
    sourcePort = 443;
    destination = "192.168.100.12:4433";
    proto = "tcp";
  }];

  networking.nat.externalInterface = "en0";
  networking.nat.internalInterfaces = [ "lo" ];
  networking.nat.internalIPs = [ "127.0.0.1/32" ];
  networking.nat.externalIP = "192.168.100.12";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?
  #Graphics Drivers
  hardware.nvidia.prime = {
    intelBusId = "PCI:0:2:0"; # Found with lspci | grep VGA
    nvidiaBusId = "PCI:1:0:0"; # Found with lspci | grep VGA
    #sync.enable = true;
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {


    # Modesetting is needed most of the time
    modesetting.enable = true;

    # Enable power management (do not disable this unless you have a reason to).
    # Likely to cause problems on laptops and with screen tearing if disabled.
    powerManagement.enable = true;

    # Use the NVidia open source kernel module (which isn't “nouveau”).
    # Support is limited to the Turing and later architectures. Full list of 
    # supported GPUs is at: 
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus 
    # Only available from driver 515.43.04+
    open = false;

    # Enable the Nvidia settings menu,
    # accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };
  #boot.initrd.kernelModules = [ "nvidia" ];
  #boot.extraModulePackages = [ config.boot.kernelPackages.nvidia_x11 ];
  boot.blacklistedKernelModules = [ "nouveau" ];
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
  boot.kernelParams = [ "i915.enable_psr=0" ];
}
