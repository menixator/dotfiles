{ ... }:

let
  listenPort = 51820;
  interfaceName = "wg-admin";
in
{
  # enable NAT
  # TODO: review NATting
  networking.nat.enable = true;
  networking.nat.externalInterface = "eth";
  networking.nat.internalInterfaces = [ interfaceName ];

  # opens the udp port on public interfaces. PLURAL
  networking.firewall.allowedUDPPorts = [ listenPort ];

  sops.secrets."wg_server/apollo_privkey" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  sops.secrets."wg_server/titan_psk" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  sops.secrets."wg_server/cronus_psk" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  sops.secrets."wg_server/yasha_psk" = {
    format = "yaml";
    sopsFile = ../../secrets/wg.yaml;
  };

  networking.wireguard.interfaces = {
    "${interfaceName}" = {
      # Determines the IP address and subnet of the server's end of the tunnel interface.
      ips = [ "10.42.42.1/24" ];

      # The port that WireGuard listens to. Must be accessible by the client.
      inherit listenPort;

      # Path to the private key file.
      privateKeyFile = "/run/secrets/wg_server/apollo_privkey";

      peers = [
        # List of allowed peers.
        {
          name = "titan";
          publicKey = "Zb2CUcOtrRpRTxj1KFbH2ZZNGhh2Y93wDvPKsrfgCGE=";
          presharedKeyFile = "/run/secrets/wg_server/titan_psk";
          allowedIPs = [ "10.42.42.2/32" ];
        }
        {
          name = "cronus";
          publicKey = "RwTMC6esfjnrrr5ObRfSihEuymYKSm2eglRa+/xTSkk=";
          presharedKeyFile = "/run/secrets/wg_server/cronus_psk";
          allowedIPs = [ "10.42.42.3/32" ];
        }
        {
          name = "yasha";
          publicKey = "MixzdGHhNq0PJKlUgOVauHUj9l8uSZUn3q/ot1GSgAc=";
          presharedKeyFile = "/run/secrets/wg_server/yasha_psk";
          allowedIPs = [ "10.42.42.4/32" ];
        }
      ];
    };
  };
}
