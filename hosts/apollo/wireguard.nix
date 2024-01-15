{ pkgs, ... }: {

  #sops.secrets."wg/japan" = {
  #  format = "yaml";
  #  sopsFile = ../../secrets/wg.yaml;
  #};

  sops.secrets."wg/germany" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  networking.firewall.preRefuseRules = ''
    # open udp port for qb-public
    iifname "wg-de" udp dport 50924 counter accept
    iifname "wg-de" tcp dport 50924 counter accept

    # open udp port for qb-private
    iifname "wg-de" udp dport 50925 counter accept
    iifname "wg-de" tcp dport 50925 counter accept

  '';

  networking.wireguard =
    let

      generateWireguardConfig =
        { ip, interfaceName, tableId, privateKeyFile, endpoint, publicKey }: {
          ips = [ "${ip}/32" ];
          # Has to be a stringe. Not a path.
          inherit privateKeyFile;
          #DNS = 10.255.0.2/32 
          allowedIPsAsRoutes = false;

          # taken from
          # https://xtls.github.io/Xray-docs-next/en/document/level-2/redirect.html
          # the ipv6 rules appear to be broken. doesn't really matter as wevpn doesnt support ipv6
          postSetup = ''
            ip -4 rule add from "${ip}" lookup ${tableId}
            ip -4 route add default dev ${interfaceName} table ${tableId}
            ip -4 rule add table main suppress_prefixlength 0


            #ip -6 rule add not fwmark <table> table <table>
            #ip -6 route add ::/0 dev wg0 table <table>
            #ip -6 rule add table main suppress_prefixlength 0
          '';
          postShutdown = ''
            ip -4 rule delete from "${ip}" lookup ${tableId}
            ip -4 route delete default dev ${interfaceName} table ${tableId}
            ip -4 rule delete table main suppress_prefixlength 0

            #ip -6 rule delete not fwmark <table> table <table>
            #ip -6 rule delete table main suppress_prefixlength 0
          '';

          peers = [{
            name = "provider";
            # maybe I have to limit this
            allowedIPs = [ "0.0.0.0/0" ];
            inherit publicKey;
            inherit endpoint;

            persistentKeepalive = 25;
          }];

        };

    in
    {
      enable = true;
      # Having the dns entries also works but sadly, the nix wireguard setup brings
      # the wireguard interface before dns is set up and DNS resolution fucks up
      interfaces = {

        #wg-jp = generateWireguardConfig {
        #  ip = "10.42.192.126";
        #  interfaceName = "wg-jp";
        #  tableId = "41";
        #  privateKeyFile = "/run/secrets/wg/japan";
        #  endpoint = "84.17.34.8:443"; # tokyo.wevpn.com
        #  inherit publicKey;
        #};

        #wg-sg = generateWireguardConfig {
        #  ip = "10.42.79.220";
        #  interfaceName = "wg-sg";
        #  tableId = "40";
        #  privateKeyFile = "/run/secrets/wg/singapore";
        #  endpoint = "84.17.38.144:443"; # singapore.wevpn.com
        #  inherit publicKey;
        #};
        wg-de = generateWireguardConfig {
          ip = "10.13.128.97";
          interfaceName = "wg-de";
          tableId = "40";
          privateKeyFile = "/run/secrets/wg/germany";
          endpoint = "93.177.73.146:1443";
          publicKey = "iUO8efJ+I11baBvdxFKiZn67KAo9sVYQKSLUikdjuQY=";
        };
      };
    };
}
