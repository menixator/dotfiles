_: {
  networking.firewall.enable = true;
  networking.nftables.enable = true;

  # nftables as a service name is silly
  # but this name wont work with journalctl UGH
  systemd.services.nftables.aliases = [ "firewall.service" ];
}
