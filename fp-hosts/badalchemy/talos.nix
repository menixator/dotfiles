{
  flake.aspects.nixos.badalchemy.talos =
    { self, config, ... }:

    let
      mkAsnFilter = asns: "$in.asn | polars is-in ${builtins.toJSON asns}";
    in
    {
      imports = [ "${self}/modules/talos/talos.nix" ];
      services.talos = {
        enable = true;
        cacheDir = "/var/cache/talos";
        tables."talos" = {
          family = "inet";
          contents = ''
            chain input {
              type filter hook input priority filter + 10; policy accept;

              ct state vmap {
                invalid : drop,
                established: accept,
                related: accept,
                new: jump input-allow,
                untracked : jump input-allow
              }
            }

            chain input-allow {
              # unfortunately there will be some duplication
              tcp dport 22 ip saddr != @wl_privileged log level info prefix "talos: @wl_privileged: unprivileged " drop;
              tcp dport 22 ip6 saddr != @wl_privileged_v6 log level info prefix "talos: @wl_privileged_v6: unprivileged "  drop;

              tcp dport 443 ip saddr != @wl_privileged ip saddr != @wl_public_asn log level info prefix "talos: @wl_public_asn: access from disallowed ip " drop;
              tcp dport 443 ip6 saddr != @wl_privileged_v6 ip6 saddr != @wl_public_asn_v6 log level info prefix "talos: @wl_public_asn_v6: access from disallowed ip " drop;

              icmp type echo-request iifname != { "lo" } ip saddr != @wl_privileged log prefix "talos: @wl_privileged: unprivileged icmpv4 echo-request " level info drop;
              icmpv6 type echo-request iifname != { "lo" } ip6 saddr != @wl_privileged_v6 log prefix "talos: @wl_privileged: unprivileged icmpv6 echo-request" level info drop;

            }
          '';
          sets =

            {
              wl_privileged = {
                source = "dbip-asn-lite";

                filters =
                  let
                    asns = [
                      # Dhiraagu MV
                      135053
                      7642

                      # TT Dotcom Sdn Bhd MY
                      9930

                      # Maxis Broadband Sdn.Bhd
                      9534
                    ];

                  in
                  [ (mkAsnFilter asns) ];

                variants = {
                  ipv4.enable = true;
                  ipv4.entries = [
                    config.hush.badalchemy.ip
                    config.hush.apollo.ip
                  ];
                  ipv6.enable = true;
                };
              };

              # wl_privileged would also open ssh
              wl_public_asn = {
                source = "dbip-asn-lite";

                filters =
                  let
                    asns = [
                      # Ooredoo MV
                      55944
                    ];
                  in
                  [ (mkAsnFilter asns) ];

                variants = {
                  ipv4.enable = true;
                  ipv6.enable = true;
                };
              };

            };
        };
      };
    };
}
