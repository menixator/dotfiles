{ ... }: {

  # allow dns requests through
  networking.firewall.preRefuseRules = ''
    iifname "wg-admin" udp dport 53 counter accept
  '';
  services.dnsmasq = {

    enable = true;

    extraConfig = ''
        interface=wg-admin
      	address=/sonarr.apollo/10.42.42.1
      	address=/radarr.apollo/10.42.42.1
      	address=/bazarr.apollo/10.42.42.1
      	address=/jackett.apollo/10.42.42.1
      	address=/qbittorrent.apollo/10.42.42.1
      	address=/qb-private.apollo/10.42.42.1
      	address=/qb-public.apollo/10.42.42.1
      	address=/jackett.apollo/10.42.42.1
        address=/pymedusa.apollo/10.42.42.1
    '';

  };

  systemd.services.dnsmasq = {
    after = [ "wireguard-wg-admin.service" ];
    requires = [ "wireguard-wg-admin.service" ];
  };

}
