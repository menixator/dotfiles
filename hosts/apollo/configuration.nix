# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running `nixos-help`).

{ config, pkgs, lib, ... }: {
  imports = [
    # Include the results of the hardware scan.
    ./storage.nix
    ./addressing.nix
    ./hardware.nix
    ../badalchemy/ssh-protection.nix
    #./container-config.nix
    ./fail2ban.nix
    #./jellyfin.nix
    ./jellyfin-baremetal.nix
    ./jellyfin-backup.nix
    #./jfa.nix
    ./jellyseerr.nix
    ./rclone.nix
    ./cloudflared.nix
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
  ];

  networking.nameservers = [ "1.1.1.1" ];
  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "apollo"; # Define your hostname.

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB60KiQOL+YTfcM6OVEV5ycbJrmhhWhwrbtVeg5qLX6M menixator@artemis"
  ];

  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    curl
  ];

  users.users.fallenbagel = {
    isNormalUser = true;
    extraGroups = [ "wheel" "wireshark" ]; # Enable ‘sudo’ for the user.
    shell = with pkgs; fish;
    packages = with pkgs; [ ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA89rp4SFyRTgoSFy0FLxmYAehUwQh6N7mVn4z1ERXji fallenbagel@MSI"
    ];
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  programs.mosh.enable = true;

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

