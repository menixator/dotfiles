# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running `nixos-help`).
{ pkgs, self, ... }:
{
  imports = [
    "${self}/common/fallenbagel.nix"
    "${self}/modules/threadfin.nix"
    # Include the results of the hardware scan.
    ./addressing.nix
    ./hardware.nix
    #./container-config.nix
    ./fail2ban.nix
    #./jellyfin.nix
    ./hestia.nix
    ./pandora.nix
    ./jellyfin.nix
    ./jellyfin-backup.nix
    ./jfa.nix
    ./jellyseerr.nix
    ./postgres.nix
    #./rclone.nix
    #./cloudflared.nix
    ./nginx.nix
    ./arr-stack.nix
    ./wireguard.nix
    ./wireguard-server.nix
    ./wireguard-dns.nix
    #./nfs.nix
    ./arr-stack/sonarr.nix
    ./arr-stack/radarr.nix
    ./arr-stack/bazarr.nix
    ./arr-stack/prowlarr.nix
    ./qb-public.nix
    ./qb-private.nix
    ./pymedusa.nix
    ./flaresolverr.nix
    ./firewall.nix
    ./talos.nix
    ./overlay.nix
    ./tailscale.nix
    #./webdav-share.nix
    ./prioritise-ipv4.nix
    #./threadfin.nix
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
}
