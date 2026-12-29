{
  flake.aspects.nixos.apollo.wireguard =
    { self, config, ... }:
    {
      sops.secrets."wg/germany" = {
        format = "yaml";
        sopsFile = "${self}/secrets/wg.yaml";
      };

      sops.secrets."wg/singapore" = {
        format = "yaml";
        sopsFile = "${self}/secrets/wg.yaml";
      };

      sops.secrets."wg/sarlink" = {
        format = "yaml";
        sopsFile = "${self}/secrets/wg.yaml";
      };

      networking.firewall.interfaces.wg-de.allowedTCPPorts = [
        50924
        50925
      ];
      networking.firewall.interfaces.wg-de.allowedUDPPorts = [
        50924
        50925
      ];

      networking.wireguard =
        let
          generateWireguardConfig =
            {
              ip,
              interfaceName,
              tableId,
              privateKeyFile,
              endpoint,
              publicKey,
            }:
            {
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

              peers = [
                {
                  name = "provider";
                  # maybe I have to limit this
                  allowedIPs = [ "0.0.0.0/0" ];
                  inherit publicKey;
                  inherit endpoint;

                  persistentKeepalive = 25;
                }
              ];
            };
        in
        {
          enable = true;
          # Having the dns entries also works but sadly, the nix wireguard setup brings
          # the wireguard interface before dns is set up and DNS resolution fucks up
          interfaces = {
            wg-de = generateWireguardConfig {
              ip = "10.13.128.97";
              interfaceName = "wg-de";
              tableId = "40";
              privateKeyFile = config.sops.secrets."wg/germany".path;
              endpoint = "93.177.73.146:1443";
              publicKey = "iUO8efJ+I11baBvdxFKiZn67KAo9sVYQKSLUikdjuQY=";
            };

            wg-sg = generateWireguardConfig {
              ip = "10.13.14.37";
              interfaceName = "wg-sg";
              tableId = "41";

              privateKeyFile = config.sops.secrets."wg/singapore".path;
              endpoint = "185.200.116.250:1443";
              publicKey = "/cNNtNWox9Rdj9/uAWczhzP9butjmExaf0/pAKWb4GY=";
            };

            wg-sarlink = generateWireguardConfig {
              ip = "10.1.0.11";
              interfaceName = "wg-sarlink";
              tableId = "42";

              privateKeyFile = config.sops.secrets."wg/sarlink".path;
              publicKey = "NIsg+zgerdYqmUknd0ulng544J9AFdmfMqHpWkij/Co=";
              endpoint = "203.104.31.105:5200"; # vpn.sarlink.net
            };
          };
        };
    };
}
