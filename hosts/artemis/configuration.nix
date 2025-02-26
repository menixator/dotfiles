{ pkgs, lib, ... }:
{

  imports = [
    ./hardware.nix
    ./mkcert.nix
    ./display.nix
    #./nfs.nix
    #./podman.nix
    ./tailscale.nix
  ];
  nix.settings.substituters = [
    "http://cache.nix"
    # "http://cache.nixos.org/" # include this line if you want it to fallback to upstream if your cache is down
  ];

  networking.hostName = "artemis"; # Define your hostname.

  #https://rbf.dev/blog/2020/05/custom-nixos-build-for-raspberry-pis/
  nix.extraOptions = ''
    extra-platforms = aarch64-linux
  '';
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # renaming the primary ethernet interface to eth
  # I didn't want to turn predictable naming off
  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", ATTR{address}=="00:15:5d:64:65:02" NAME="eth"
  '';

  hardware.opengl.enable = true;
  hardware.opengl.extraPackages = [ pkgs.mesa.drivers ];

  # Use latest kernel and packages
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # https://github.com/NixOS/nixpkgs/blob/53b33eee255deecc35cdb5ee452dfc460ac2a0f1/nixos/modules/profiles/all-hardware.nix#L49-L51
  # https://www.linux-kvm.org/page/Nested_Guests
  # To enable nested virt
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModprobeConfig = "options kvm_amd nested=1";

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # https://discourse.nixos.org/t/18273
  #boot.loader.grub.enable = true;
  #boot.loader.grub.device = "nodev";
  #boot.loader.grub.version = 2;
  #boot.loader.grub.efiSupport = true;
  #boot.loader.grub.efiInstallAsRemovable = true;
  # set the resolution for grub
  #boot.loader.grub.gfxmodeEfi = "1920x1080";
  #boot.loader.grub.gfxmodeEfi = "2560x1440";
  #boot.loader.grub.font = "${pkgs.hack-font}/share/fonts/hack/Hack-Regular.ttf";
  #boot.loader.grub.fontSize = 36;

  # Pick only one of the below networking options.

  # Enables wireless support via wpa_supplicant.
  # networking.wireless.enable = true;

  # NOTE: setting enableIpv6 to false does not sit well with NetworkManager for some reason.
  # Might have something to do with not explicitly disabling ipv6 for the
  # particular interfaces. Regardless, since NetworkManager refuses to play ball,
  # I decided to nuke it and use dhcpcd to bootstrap the network instead.
  # More Information :https://github.com/NixOS/nixpkgs/issues/87802
  networking.enableIPv6 = false;

  # Easiest to use and most distros use this by default.
  # TODO: disable this
  #networking.networkmanager.enable = true;
  networking.dhcpcd = {
    enable = true;
    allowInterfaces = [
      "eth"
      "eth0"
    ];
  };

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Set the console font
  console = with pkgs; {
    #font = "Lat2-Terminus16";
    earlySetup = true;
    font = "${terminus_font}/share/consolefonts/ter-132n.psf.gz";
    packages = [ terminus_font ];
    #keyMap = "us";
    useXkbConfig = true; # use xkbOptions in tty.
  };

  # Enable the X11 windowing system.
  #services.xserver = {
  #  enable = true;
  #  desktopManager = { xterm.enable = false; };
  #  displayManager = {
  #    defaultSession = "none+i3";
  #    startx = { enable = true; };
  #  };

  #  windowManager.i3 = {
  #    enable = true;
  #    extraPackages = with pkgs; [ dmenu i3status i3lock i3blocks feh ];
  #  };
  #};

  virtualisation.hypervGuest.videoMode = "2560x1440";
  boot.blacklistedKernelModules = [
    #"hyperv_fb"
    "nouveau"
  ];

  # services.xserver.xkbOptions = {
  #   "eurosign:e";
  #   "caps:escape" # map caps to escape.
  # };

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  hardware.pulseaudio.enable = false;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.menixator = {
    packages = with pkgs; [ ];
    # TODO: is video even needed?
    extraGroups = [
      "video"
      "docker"
    ];
  };

  programs.fish.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    home-manager
    nftables

    turbovnc
  ];

  virtualisation.docker = {
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  services.openssh = {
    settings = {
      PasswordAuthentication = true;
    };
  };

  networking.firewall.enable = lib.mkDefault false;

}
