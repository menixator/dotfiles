{ config, ... }: {

  sops.secrets."wg_server/titan_privkey" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  sops.secrets."wg_server/titan_psk" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  networking.nat.enable = true;
  networking.nat.externalInterface = "wg-admin";
  networking.nat.internalInterfaces = [ "eth0" ];
  networking.nat.mark = 4;
  networking.nat.priorityOffset = 3;

  services.tproxy.preRules = ''
    ip daddr ${config.hush.apollo.ip} udp dport 51820 counter return
  '';

  networking.wireguard =
    let
      generateWireguardConfig =
        { ip
        , interfaceName
        , tableId
        , privateKeyFile
        , endpoint
        , publicKey
        , presharedKeyFile
        }: {
          ips = [ "${ip}/32" ];
          # Has to be a string. Not a path.
          inherit privateKeyFile;
          #DNS = 10.255.0.2/32 
          allowedIPsAsRoutes = false;

          # taken from
          # the ipv6 rules appear to be broken. doesn't really matter as we
          # don't support ipv6
          postSetup = ''
            ip -4 route add 10.42.42.0/24 dev wg-admin
            ip -4 rule add from "${ip}" lookup ${tableId}
            ip -4 route add default dev ${interfaceName} table ${tableId}
            ip -4 rule add table main suppress_prefixlength 0


            #ip -6 rule add not fwmark <table> table <table>
            #ip -6 route add ::/0 dev wg0 table <table>
            #ip -6 rule add table main suppress_prefixlength 0
          '';
          postShutdown = ''
            ip -4 route delete 10.42.42.0/24 dev wg-admin
            ip -4 rule delete from "${ip}" lookup ${tableId}
            ip -4 route delete default dev ${interfaceName} table ${tableId}
            ip -4 rule delete table main suppress_prefixlength 0

            #ip -6 rule delete not fwmark <table> table <table>
            #ip -6 rule delete table main suppress_prefixlength 0
          '';

          peers = [{
            name = "apollo";
            # maybe I have to limit this
            allowedIPs = [ "0.0.0.0/0" ];
            inherit publicKey;
            inherit endpoint;
            inherit presharedKeyFile;
            persistentKeepalive = 25;
          }];
        };

    in
    {
      enable = true;
      interfaces.wg-admin = generateWireguardConfig {
        ip = "10.42.42.2";
        privateKeyFile = "/run/secrets/wg_server/titan_privkey";
        presharedKeyFile = "/run/secrets/wg_server/titan_psk";
        interfaceName = "wg-admin";
        tableId = "40";
        endpoint = "${config.hush.apollo.ip}:51820";
        publicKey = "8lUEpoCyZbZfwbhzdbNoo7VN+ENYSEZ2tXA2hea590g=";
      };
    };
}
