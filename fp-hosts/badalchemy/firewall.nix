{
  flake.aspects.nixos.badalchemy.firewall =
    { lib, ... }:
    {
      networking.firewall.enable = true;
      networking.nftables.enable = true;

      # nftables as a service name is silly
      # but this name wont work with journalctl UGH
      systemd.services.nftables.aliases = [ "firewall.service" ];

      # dont let nftables flush ruleset ever
      networking.nftables.flushRuleset = lib.mkForce false;
    };
}
