# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  inputs,
  lib,
  config,
  pkgs,
  self,
  ...
}:
{
  imports = [
    # Include the results of the hardware scan.
    #../modules/networking/firewall.nix
    #"${self}/modules/tproxy.nix"
    #"${self}/modules/nginx-ext.nix"
    #"${self}/modules/deploy.nix"
    "${self}/modules/global-registry.nix"
    ../../common/features/wireshark.nix
    ./netns.nix
    ./nginx-null.nix
    ./meta.nix
    ./polkit.nix
    ./sign.nix
  ];

  # Use noto monochrome emoji as the default emoji font
  # TODO: maybe try out openmoji

  networking.nftables.enable = true;

  fonts.fontconfig.defaultFonts.emoji = [ "Noto Emoji" ];

  fonts.enableDefaultPackages = false;
  fonts.packages = with pkgs; [
    dejavu_fonts
    freefont_ttf
    gyre-fonts # TrueType substitutes for standard PostScript fonts
    liberation_ttf
    unifont
    openmoji-black
    noto-fonts-monochrome-emoji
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

  nix = {
    package = pkgs.nixVersions.latest; # or versioned attributes like nixVersions.nix_2_8
    # This will add each flake input as a registry
    # To make nix3 commands consistent with your flake
    registry = lib.mapAttrs (_: value: { flake = value; }) (
      lib.filterAttrs (
        key: _value:
        !(builtins.elem key [
          "nixpkgs"
          "bleeding"
        ])
      ) inputs
    );

    globalRegistry =
      let
        # nix does this really fucking annoying thing where it will claim the
        # nixpkgs key from the global registry. And you cant override it with
        # the system registry. It means that all the flakes you create with an
        # indirect reference to the `nixpkgs' registry entry is actually
        # pointing at nixpkgs-unstable, meaning whatever you build for it
        # usually gets fetched from cache. The best part about is, the nix3
        # commands like nix shell ... will actually use the system registry
        # instead of the global one for some reason. It's a mess.

        # But with this
        # nixpkgs, n= whatever nixpkgs this flake uses as an input
        # bleeding, b= bleeding
        # nixpkgs-unstable, u = actual unstable. Indirect reference so it will stay fresh.

        nixpkgs = {
          flake = inputs.nixpkgs;
        };

        bleeding = {
          flake = inputs.bleeding;
        };
        unstable = {
          to = {
            owner = "NixOS";
            ref = "nixpkgs-unstable";
            repo = "nixpkgs";
            type = "github";
          };
        };
      in

      {

        inherit nixpkgs;
        inherit bleeding;
        nixpkgs-unstable = unstable;

        # shorthands
        n = nixpkgs;
        b = bleeding;
        u = unstable;
      };

    # This will additionally add your inputs to the system's legacy channels
    # Making legacy nix commands consistent as well, awesome!
    nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;

    settings = {
      # Enable flakes and new 'nix' command
      # repl flake enables flake support for `nix-repl`
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
      # Deduplicate and optimize nix store
      auto-optimise-store = true;

      # disable the 'warning: Git tree '<path>' is dirty'
      warn-dirty = false;

      # https://nix.dev/manual/nix/latest/command-ref/conf-file#conf-use-xdg-base-directories
      use-xdg-base-directories = true;

      #nix-community.cachix.org is for nix community gh repos
      substituters = [
        "https://nix-community.cachix.org"
        "https://tweag-topiary.cachix.org"
      ];

      trusted-substituters = [
        "https://nix-community.cachix.org"
        "https://tweag-topiary.cachix.org"
      ];

      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "artemis-1:TOp0lzynwiU/+h+eRn+Q6m6nr0fTK9a9ihbdzkU1E9A="
        "tweag-topiary.cachix.org-1:8TKqya43LAfj4qNHnljLpuBnxAY/YwEBfzo3kzXxNY0="
      ];

    };
  };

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

  networking.firewall = {
    logRefusedConnections = true;
    logRefusedPackets = true;
    logReversePathDrops = true;
  };

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;

    #permitRootLogin = "no";
    #passwordAuthentication = false;

    settings = {
      PermitRootLogin = lib.mkDefault "no";
      PasswordAuthentication = lib.mkDefault false;
      KbdInteractiveAuthentication = lib.mkDefault false;
    };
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
