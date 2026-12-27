{
  flake.aspects.nixos.apollo.configuration =

    # Edit this configuration file to define what should be installed on
    # your system.  Help is available in the configuration.nix(5) man page
    # and in the NixOS manual (accessible by running `nixos-help`).
    { pkgs, self, ... }:
    {
      imports = [
        self.aspects.nixos.common.user-fallenbagel

        "${self}/modules/threadfin.nix"
        # Include the results of the hardware scan.
        self.aspects.nixos.apollo.addressing
        self.aspects.nixos.apollo.hardware
        #self.aspects.nixos.apollo.container-config
        self.aspects.nixos.apollo.fail2ban
        #self.aspects.nixos.apollo.jellyfin
        self.aspects.nixos.apollo.hestia
        self.aspects.nixos.apollo.pandora
        self.aspects.nixos.apollo.jellyfin
        self.aspects.nixos.apollo.jellyfin-backup
        self.aspects.nixos.apollo.jfa
        self.aspects.nixos.apollo.jellyseerr
        self.aspects.nixos.apollo.postgres
        #self.aspects.nixos.apollo.rclone
        #self.aspects.nixos.apollo.cloudflared
        self.aspects.nixos.apollo.nginx
        self.aspects.nixos.apollo.arr-stack
        self.aspects.nixos.apollo.wireguard
        self.aspects.nixos.apollo.wireguard-server
        self.aspects.nixos.apollo.wireguard-dns
        #self.aspects.nixos.apollo.nfs
        # arr-stack
        self.aspects.nixos.apollo.sonarr
        self.aspects.nixos.apollo.radarr
        self.aspects.nixos.apollo.bazarr
        self.aspects.nixos.apollo.prowlarr

        self.aspects.nixos.apollo.qb-public
        self.aspects.nixos.apollo.qb-private
        self.aspects.nixos.apollo.pymedusa
        self.aspects.nixos.apollo.flaresolverr
        self.aspects.nixos.apollo.firewall
        self.aspects.nixos.apollo.talos
        self.aspects.nixos.apollo.overlay
        self.aspects.nixos.apollo.tailscale
        #self.aspects.nixos.apollo.webdav-share
        self.aspects.nixos.apollo.prioritise-ipv4
        #self.aspects.nixos.apollo.threadfin
      ];

      deploy.nodeConfig = {
        hostname = "apollo";
        confirmTimeout = 180;
      };

      networking.nameservers = [ "1.1.1.1" ];
      # Use the systemd-boot EFI boot loader.
      boot.loader.systemd-boot.enable = true;
      # /boot is a 500M ESP and uncapped generations filled it
      boot.loader.systemd-boot.configurationLimit = 5;
      boot.loader.efi.canTouchEfiVariables = true;

      boot.kernelModules = [ "tcp_bbr" ];
      boot.kernel.sysctl = {
        "net.core.default_qdisc" = "fq";
        "net.ipv4.tcp_congestion_control" = "bbr";
      };

      networking.hostName = "apollo"; # Define your hostname.

      users.users.root.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB60KiQOL+YTfcM6OVEV5ycbJrmhhWhwrbtVeg5qLX6M menixator@artemis"
      ];

      environment.systemPackages = with pkgs; [
        vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
        wget
        curl
        cryptsetup
      ];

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
    };
}
