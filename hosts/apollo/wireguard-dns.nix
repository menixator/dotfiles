{
  flake.aspects.nixos.apollo.wireguard-dns =
    { lib, config, ... }:
    {
      networking.firewall.interfaces.wg-admin.allowedUDPPorts = [ 53 ];

      services.dnsmasq = {
        enable = true;

        settings =
          let
            entries =
              let
                apolloAcme = config.security.acme;
              in
              # assume all the non public dns entries that apollo has have to be added as
              # static dns entries
              lib.pipe apolloAcme.secondaryEntries [
                # only the non-publicized entries
                (builtins.filter (entry: !entry.publicized))
                (map (entry: [ entry.fqdn ] ++ apolloAcme.certs."${entry.fqdn}".extraDomainNames))
                lib.flatten
                (map (fqdn: "/${fqdn}/10.42.42.1"))
              ];
          in
          {
            interface = "wg-admin";
            bind-interfaces = true;
            address = entries;
          };
        resolveLocalQueries = false;
      };

      systemd.services.dnsmasq = {
        after = [ "wireguard-wg-admin.service" ];
        requires = [ "wireguard-wg-admin.service" ];
      };
    };
}
