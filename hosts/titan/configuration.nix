{ pkgs, lib, ... }:
{
  imports = [
    ./hardware.nix
    ./adguardhome.nix
    ./nginx.nix
    ./vaultwarden.nix
    ./samba.nix
    ./gpio-fan.nix
    ./journald.nix
    ./wireguard.nix
    ./firefly.nix
    ./postgres.nix
    #./wstunnel.nix
    ./binarycache.nix
    ./lancache.nix
    ./qos.nix
  ];

  users.users.menixator.extraGroups = [ "storage" ];

  # only have longer timeouts for arm devices
  deploy.nodeConfig = {
    hostname = "titan";
    activationTimeout = 65535;
    confirmTimeout = 65535;
  };

  # turn off man pages
  documentation.man.enable = false;
  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;
  # Enables the generation of /boot/extlinux/extlinux.conf
  # boot.loader.generic-extlinux-compatible.enable = lib.mkDefault false;

  #boot.loader.raspberryPi = {
  #  version = 4;
  #  enable = true;
  #  firmwareConfig = ''
  #    dtoverlay=dpio-fan,gpiopin=14,temp=60000
  #    # Hello I am a test comment
  #  '';

  #  # uboot is not available for rpi4
  #  uboot.enable = false;
  #};

  networking.hostName = "titan";

  networking.interfaces.eth0.ipv4.addresses = [
    {
      address = "192.168.100.2";
      prefixLength = 24;
    }
    {
      address = "192.168.100.3";
      prefixLength = 24;
    }
    {
      address = "192.168.100.4";
      prefixLength = 24;
    }
  ];

  networking.defaultGateway = "192.168.100.1";
  networking.nameservers = [ "192.168.100.2" ];

  networking.useDHCP = false;
  # TODO: is this necessary?
  networking.dhcpcd.enable = false;

  # turn on ip forwarding
  boot = {
    kernelModules = [
      "nf_nat_ftp"
      "gpio-fan"
    ];
    kernel.sysctl = {
      "net.ipv4.conf.all.forwarding" = true;
      "net.ipv4.conf.default.forwarding" = true;
    };
  };

  # removing zfs
  boot.supportedFilesystems = lib.mkOverride 99 [
    "btrfs"
    "reiserfs"
    "vfat"
    "f2fs"
    "xfs"
    "ntfs"
    "cifs"
  ];

  services.tproxy = {
    enable = true;
    excludeMarks = [
      2
      3
      4
      5
      6
      7
    ];
    dummyMark = 1;

    tcp = {
      host = "127.0.0.1";
      port = 12345;
    };
    udp = {
      host = "127.0.0.1";
      port = 12345;
    };

    preRules = ''
      ip saddr 192.168.100.13 counter return
      udp dport 53 return
    '';
  };

  environment.systemPackages = with pkgs; [
    # vcgencmd
    libraspberrypi
    (pkgs.stdenv.mkDerivation rec {
      pname = "vclog";
      version = "d43fef7714551e17661f2a805d7ee077ae9a7777";

      src = pkgs.fetchFromGitHub {
        owner = "raspberrypi";
        repo = "utils";
        rev = "d43fef7714551e17661f2a805d7ee077ae9a7777";
        hash = "sha256-1DcqYahW0GNxcvVsJD6iFXtjbUByvEfe1bhvuTsVWXM=";
      };

      sourceRoot = "./source/vclog";

      nativeBuildInputs = with pkgs; [ cmake ];
      buildInputs = with pkgs; [ ];
      installPhase = ''
        install -Dm755 vclog $out/bin/vclog
      '';
      enableParallelBuilding = true;
    })
  ];

  # enable password auth
  # TODO: disable this completely
  services.openssh.settings.PasswordAuthentication = true;
  # TODO: test if this is required for PasswordAuthentication to be possible.
  services.openssh.settings.KbdInteractiveAuthentication = true;
  #services.openssh.passwordAuthentication = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # This makes the build be a .img instead of a .img.zst
  #sdImage.compressImage = false;

  # Disable ipv6
  networking.enableIPv6 = false;
}
