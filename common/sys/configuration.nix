# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    # Include the results of the hardware scan.
    #../modules/networking/firewall.nix
    #"${self}/modules/tproxy.nix"
    #"${self}/modules/nginx-ext.nix"
    #"${self}/modules/deploy.nix"
    #"${self}/modules/global-registry.nix"
    #../../common/features/wireshark.nix
    #./nginx-null.nix
    #./meta.nix
    #./polkit.nix
    #./sign.nix
    #./netns.nix
  ];

  sops = {
    #defaultSopsFile = ../../secrets.yaml;
    #age.keyFile = /home/menixator/.config/sops/age/key.txt;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  };

  #boot.tmp.useTmpfs = true;
  #boot.tmp.cleanOnBoot = true;

  environment.enableAllTerminfo = true;

  # Set your time zone.
  time.timeZone = "Indian/Maldives";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Password feedback for sudo
  security.sudo.extraConfig = ''
    Defaults pwfeedback
  '';

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages =
    with pkgs;
    [
      home-manager
      nftables
      vim
      wget
      # TODO: allow running tcpdump as a user
      tcpdump
      # telnet, ftp
      inetutils
      lsof
      libva-utils

      # lspci
      pciutils

      lshw

      httpie
    ]
    ++
      # alternative to strace. Does not work on aarch64.
      (lib.lists.optional (pkgs.stdenv.hostPlatform == "x86_64-linux") intentrace);

  programs.fish.enable = true;
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.menixator = {
    isNormalUser = true;
    shell = with pkgs; fish;
    # TODO: move wireshark to separate file
    extraGroups = [
      "wheel"
      "wireshark"
    ]; # Enable ‘sudo’ for the user.
    packages = with pkgs; [ ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB60KiQOL+YTfcM6OVEV5ycbJrmhhWhwrbtVeg5qLX6M menixator@artemis"
    ];
  };

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = lib.mkDefault "23.05"; # Did you read the comment?
}
