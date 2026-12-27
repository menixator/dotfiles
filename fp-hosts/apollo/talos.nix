{
  flake.aspects.nixos.apollo.talos =
    { self, config, ... }:

    let
      mkAsnFilter = asns: "polars col asn | polars is-in (${builtins.toJSON asns})";
      mkCountryFilter = countries: "polars col country | polars is-in (${builtins.toJSON countries})";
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
              # port 22 is only open to privileged sets
              tcp dport { 22 } ip saddr != @wl_privileged log level info prefix "talos: @wl_privileged: unprivileged access attempt to privileged port " drop;
              tcp dport { 22 } ip6 saddr != @wl_privileged_v6 log level info prefix "talos: @wl_privileged_v6: unprivileged access attempt to privileged port " drop;

              udp dport { 41641 } ip saddr != @wl_privileged log level info prefix "talos: @wl_privileged: unprivileged access attempt to privileged port " drop;
              udp dport { 22 } ip6 saddr != @wl_privileged_v6 log level info prefix "talos: @wl_privileged_v6: unprivileged access attempt to privileged port " drop;

              iifname != { "wg-admin", "mesh" } tcp dport { 443, 80 } ip saddr != @wl_public ip saddr != @wl_public_asn ip saddr != @wl_public_icloud log level info prefix "talos: @wl_public: access from disallowed ip " drop;
              iifname != { "wg-admin", "mesh"  } tcp dport { 443, 80 } ip6 saddr != @wl_public_v6 ip6 saddr != @wl_public_asn_v6 ip6 saddr != @wl_public_icloud_v6 log level info prefix "talos: @wl_public_v6: access from disallowed ip " drop ;

              # TODO: add wg-admin and lo to trusted interfaces and add them as excludes here
              icmp type echo-request iifname != { "lo", "wg-admin", "mesh" } ip saddr != @wl_privileged log prefix "talos: @wl_privileged: unprivileged icmpv4 echo-request " level info drop;
              icmpv6 type echo-request iifname != { "lo", "wg-admin", "mesh" } ip6 saddr != @wl_privileged_v6 log prefix "talos: @wl_privileged: unprivileged icmpv6 echo-request" level info drop;

            }
          '';
          sets =

            let
              publicCountries = [
                "MV"
                "MY"
                "IE"
              ];
              countryFilter = mkCountryFilter publicCountries;
            in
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
                  ipv6.enable = true;
                };
              };

              wl_public = {
                source = "dbip-country-lite";

                filters = [ countryFilter ];

                variants = {
                  ipv4.enable = true;
                  ipv4.entries = [
                    config.hush.badalchemy.ip
                  ];
                  ipv6.enable = true;
                };
              };

              # wl_public is country-sourced and wl_privileged would also open ssh
              wl_public_asn = {
                source = "dbip-asn-lite";

                filters =
                  let
                    asns = [
                      # BT Group UK
                      2856
                    ];
                  in
                  [ (mkAsnFilter asns) ];

                variants = {
                  ipv4.enable = true;
                  ipv6.enable = true;
                };
              };

              wl_public_icloud = {
                source = "icloud-relay";

                filters = [ countryFilter ];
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
