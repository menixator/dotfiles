{
  flake.aspects.nixos.mizora.dnsmasq =
    { lib, config, ... }:
    {
      networking.firewall.interfaces.wg-admin.allowedUDPPorts = [ 53 ];

      services.dnsmasq = {
        enable = true;

        settings =
          let
            entries =
              let
                acme = config.security.acme;
              in
              # assume all the non public dns entries that apollo has have to be added as
              # static dns entries
              lib.pipe acme.primaryEntries [
                # only the non-publicized entries
                (builtins.filter (entry: !entry.publicized))
                (map (entry: [ entry.fqdn ] ++ acme.certs."${entry.fqdn}".extraDomainNames))
                lib.flatten
                (map (fqdn: "/${fqdn}/192.168.18.233"))
              ];
          in
          {
            interface = "eth";
            bind-interfaces = true;
            address = entries;
            no-hosts = true;

            # Explicitly disable DHCP/TFTP on all interfaces (belt-and-suspenders)
            no-dhcp-interface = [ "*" ];

            # Optional: specify upstream DNS servers if needed
            server = [
              "1.1.1.1"
              "8.8.8.8"
            ];
          };
        resolveLocalQueries = false;
      };
    };
}
