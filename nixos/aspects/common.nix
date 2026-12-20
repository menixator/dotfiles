_: {
  flake.aspects.nixos.common.base =
    {
      self,
      inputs,
      pkgs,
      lib,
      ...
    }:
    {
      imports = [
        inputs.sops.nixosModules.sops
        inputs.private.nixosModules.hush

        self.modules.nixos.acme-ext
        self.modules.nixos.tproxy
        self.modules.nixos.nginx-cloudflare-realips
        self.modules.nixos.global-registry

        # these are not really modules
        self.modules.nixos.nginx-null-cert
        self.modules.nixos.generate-nix-cache-key

        self.aspects.nixos.common.polkit
        self.aspects.nixos.common.deploy
        self.aspects.nixos.common.wireshark-cli
        self.aspects.nixos.common.wireguard-netns
        self.aspects.nixos.common.openssh
        self.aspects.nixos.common.fonts
        self.aspects.nixos.common.firewall
        self.aspects.nixos.common.nixd
        self.aspects.nixos.common.user-menixator
        self.aspects.nixos.common.sops
      ];

      nixpkgs.overlays = [
        self.overlays.nushell-wrapped
      ];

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
    };
}
