{
  flake.modules.nixos.firewall =
    {
      config,
      lib,
      ...
    }:
    let

      cfg = config.networking.firewall;

      ifaceSet = lib.concatStringsSep ", " (map (x: ''"${x}"'') cfg.trustedInterfaces);

      portsToNftSet =
        ports: portRanges:
        lib.concatStringsSep ", " (
          map toString ports ++ map (x: "${toString x.from}-${toString x.to}") portRanges
        );
      # log [prefix quoted_string] [level syslog-level] [flags log-flags]
      # log group nflog_group [prefix quoted_string] [queue-threshold value] [snaplen size]
      # log level audit
      validateLogObject =
        { logging, parentPath }:
        let
          mkAssertion = assertion: message: { inherit assertion message; };
        in
        if logging.level == "audit" then
          [
            (mkAssertion (
              logging.prefix == null
            ) "${parentPath}.level is set to 'audit'. You cannot set a prefix when setting level to audit")
            (mkAssertion (
              logging.flags == [ ]
            ) "${parentPath}.level is set to 'audit'. You cannot set flags when setting the level to audit")
            (mkAssertion (
              logging.group == null
            ) "${parentPath}.level is set to 'audit'. You cannot set group when setting the level to audit")
            (mkAssertion (logging.queueThreshold == null)
              "${parentPath}.level is set to 'audit'. You cannot set a queueThreshold when setting the level to audit"
            )
            (mkAssertion (
              logging.snaplen == null
            ) "${parentPath}.level is set to 'audit'. You cannot set a snaplen when setting the level to audit")
          ]
        else if logging.group != null then
          [
            (mkAssertion (
              logging.level == null
            ) "${parentPath}.group is set. You cannot set a logging level when group is set")
            (mkAssertion (
              logging.flags == [ ]
            ) "${parentPath}.group is set. You cannot set flags when group is set")
          ]
        else
          [ ];

      mkLogStatement =
        defaultPrefix: logging:
        let
          prefix = if logging.prefix == null || logging.prefix == "" then defaultPrefix else logging.prefix;
        in
        if logging.level == "audit" then
          "log level audit"
        else if logging.group != null then
          lib.pipe
            [
              "log"
              "group ${builtins.toString logging.group}"
              # TODO: escaping
              "prefix \"${prefix}\""
              (lib.optionalString (
                logging.queueThreshold != null
              ) "queue-threshold ${builtins.toString logging.queueThreshold}")
              (lib.optionalString (logging.snaplen != null) "snaplen ${builtins.toString logging.snaplen}")
            ]
            [
              (builtins.filter (v: v != ""))
              (lib.concatStringsSep " ")
            ]
        else
          lib.pipe
            [
              "log"
              # TODO: escaping
              "prefix \"${prefix}\""
              (lib.optionalString (logging.level != null) "level ${logging.level}")
              (lib.optionalString (logging.flags != [ ]) "flags ${lib.concatStringsSep "," logging.flags}")
            ]
            [
              (builtins.filter (v: v != ""))
              (lib.concatStringsSep " ")
            ];

    in

    {

      disabledModules = [ "services/networking/firewall-nftables.nix" ];

      options = {

        networking.firewall = {
          extraInputRules = lib.mkOption {
            type = lib.types.lines;
            default = "";
            example = "ip6 saddr { fc00::/7, fe80::/10 } tcp dport 24800 accept";
            description = ''
              Additional nftables rules to be appended to the input-allow
              chain.

              This option only works with the nftables based firewall.
            '';
          };

          logging =
            let
              loggingType =
                readOnlyEnable:
                lib.types.submodule {
                  options = {
                    enable = lib.mkOption {
                      type = lib.types.bool;
                      description = "Enable logging for this category";
                      readOnly = readOnlyEnable;
                    };

                    prefix = lib.mkOption {
                      type = lib.types.nullOr (
                        lib.types.addCheck lib.types.str (str: (builtins.stringLength str) <= 128)
                      );
                      description = "Log message prefix. Max length is 128";
                      default = null;
                    };

                    group = lib.mkOption {
                      type = lib.types.nullOr lib.types.ints.u16;
                      default = null;
                      description = "NFLOG group to send messages to";
                    };

                    level = lib.mkOption {
                      type = lib.types.nullOr (
                        lib.types.enum [
                          "emerg"
                          "alert"
                          "crit"
                          "err"
                          "warn"
                          "notice"
                          "info"
                          "debug"
                          "audit"
                        ]
                      );
                      description = "Syslog level of logging";
                      default = null;
                    };
                    # implies group != null;
                    snaplen = lib.mkOption {
                      type = lib.types.nullOr lib.types.ints.u32;
                      description = "Length of the packet payload to include in netlink message";
                      default = null;
                    };
                    queueThreshold = lib.mkOption {
                      type = lib.types.nullOr lib.types.ints.u32;
                      description = "Number of packets to queue inside the kernel before sending them to userspace";
                      default = null;
                    };

                    flags = lib.mkOption {
                      type = lib.types.listOf (
                        lib.types.uniq (
                          lib.types.enum [
                            "tcp sequence"
                            "tcp options"
                            "ip options"
                            "skuid"
                            "ether"
                            "all"
                          ]
                        )
                      );
                      description = "Syslog level of logging";
                      default = [ ];
                    };
                  };
                };
            in

            lib.mkOption {
              type = lib.types.submodule {

                options = {
                  rpfilter = lib.mkOption {
                    type = loggingType true;
                    description = "How to log path drops";
                    default = { };
                  };
                  connections = lib.mkOption {
                    type = loggingType true;
                    description = "How to log refused connections";
                    default = { };
                  };

                  unicasts = lib.mkOption {
                    type = loggingType true;
                    description = "How to log refused/dropped unicasts";
                    default = { };
                  };
                  broadcasts = lib.mkOption {
                    type = loggingType false;
                    description = "How to log refused/dropped broadcasts";
                    default = { };
                  };
                  multicasts = lib.mkOption {
                    type = loggingType false;
                    description = "How to log refused/dropped multilcasts";
                    default = { };
                  };
                };
              };
              default = { };
              description = "Logging configuration";
            };

          extraForwardRules = lib.mkOption {
            type = lib.types.lines;
            default = "";
            example = "iifname wg0 accept";
            description = ''
              Additional nftables rules to be appended to the forward-allow
              chain.

              This option only works with the nftables based firewall.
            '';
          };

          extraReversePathFilterRules = lib.mkOption {
            type = lib.types.lines;
            default = "";
            example = "fib daddr . mark . iif type local accept";
            description = ''
              Additional nftables rules to be appended to the rpfilter-allow
              chain.

              This option only works with the nftables based firewall.
            '';
          };
        };

      };

      config = lib.mkIf (cfg.enable && config.networking.nftables.enable) {

        assertions = [
          {
            assertion = cfg.extraCommands == "";
            message = "extraCommands is incompatible with the nftables based firewall: ${cfg.extraCommands}";
          }
          {
            assertion = cfg.extraStopCommands == "";
            message = "extraStopCommands is incompatible with the nftables based firewall: ${cfg.extraStopCommands}";
          }
          {
            assertion = cfg.pingLimit == null || !(lib.hasPrefix "--" cfg.pingLimit);
            message = "nftables syntax like \"2/second\" should be used in networking.firewall.pingLimit";
          }
          {
            assertion = config.networking.nftables.rulesetFile == null;
            message = "networking.nftables.rulesetFile conflicts with the firewall";
          }
        ]
        ++ (lib.pipe cfg.logging [
          (lib.mapAttrsToList (
            key: logging:
            validateLogObject {
              inherit logging;
              parentPath = "networking.firewall.logging.${key}";
            }
          ))
          (lib.foldr (p: c: p ++ c) [ ])
        ]);

        networking.firewall.logging = {
          rpfilter.enable = lib.mkDefault cfg.logReversePathDrops;
          connections.enable = lib.mkDefault cfg.logRefusedConnections;
          unicasts.enable = lib.mkDefault cfg.logRefusedPackets;
          broadcasts.enable = lib.mkDefault (!cfg.logRefusedUnicastsOnly);
          multicasts.enable = lib.mkDefault (!cfg.logRefusedUnicastsOnly);
        };

        networking.nftables.tables."nixos-fw".family = "inet";
        networking.nftables.tables."nixos-fw".content = ''
          set temp-ports {
            comment "Temporarily opened ports"
            type inet_proto . inet_service
            flags interval
            auto-merge
          }

          ${lib.optionalString (cfg.checkReversePath != false) ''
            chain rpfilter {
              type filter hook prerouting priority mangle + 10; policy drop;

              meta nfproto ipv4 udp sport . udp dport { 67 . 68, 68 . 67 } accept comment "DHCPv4 client/server"
              fib saddr . mark ${lib.optionalString (cfg.checkReversePath != "loose") ". iif"} oif exists accept

              jump rpfilter-allow

              ${lib.optionalString cfg.logReversePathDrops (
                mkLogStatement "rpfilter drop: " cfg.logging.rpfilter
              )}

            }
          ''}

          chain rpfilter-allow {
            ${cfg.extraReversePathFilterRules}
          }

          chain input {
            type filter hook input priority filter; policy drop;

            ${lib.optionalString (
              ifaceSet != ""
            ) ''iifname { ${ifaceSet} } accept comment "trusted interfaces"''}

            # Some ICMPv6 types like NDP is untracked
            ct state vmap {
              invalid : drop,
              established : accept,
              related : accept,
              new : jump input-allow,
              untracked: jump input-allow,
            }

            ${
              lib.optionalString cfg.logRefusedConnections ''
                tcp flags syn / fin,syn,rst,ack ${mkLogStatement "refused connection: " cfg.logging.connections}
              ''

            }
            ${lib.optionalString (cfg.logRefusedPackets && !cfg.logRefusedUnicastsOnly) ''
              pkttype broadcast ${mkLogStatement "refused broadcast: " cfg.logging.broadcasts}
              pkttype multicast ${mkLogStatement "refused multicast: " cfg.logging.multicasts}
            ''}
            ${lib.optionalString cfg.logRefusedPackets ''
              pkttype host ${mkLogStatement "refused packet: " cfg.logging.unicasts}
            ''}

            ${lib.optionalString cfg.rejectPackets ''
              meta l4proto tcp reject with tcp reset
              reject
            ''}

          }

          chain input-allow {

            ${lib.concatStrings (
              lib.mapAttrsToList (
                iface: cfg:
                let
                  ifaceExpr = lib.optionalString (iface != "default") "iifname ${iface}";
                  tcpSet = portsToNftSet cfg.allowedTCPPorts cfg.allowedTCPPortRanges;
                  udpSet = portsToNftSet cfg.allowedUDPPorts cfg.allowedUDPPortRanges;
                in
                ''
                  ${lib.optionalString (tcpSet != "") "${ifaceExpr} tcp dport { ${tcpSet} } accept"}
                  ${lib.optionalString (udpSet != "") "${ifaceExpr} udp dport { ${udpSet} } accept"}
                ''
              ) cfg.allInterfaces
            )}

            meta l4proto . th dport @temp-ports accept

            ${lib.optionalString cfg.allowPing ''
              icmp type echo-request ${
                lib.optionalString (cfg.pingLimit != null) "limit rate ${cfg.pingLimit}"
              } accept comment "allow ping"
            ''}

            icmpv6 type != { nd-redirect, 139 } accept comment "Accept all ICMPv6 messages except redirects and node information queries (type 139).  See RFC 4890, section 4.4."
            ip6 daddr fe80::/64 udp dport 546 accept comment "DHCPv6 client"

            ${cfg.extraInputRules}

          }

          ${lib.optionalString cfg.filterForward ''
            chain forward {
              type filter hook forward priority filter; policy drop;

              ct state vmap {
                invalid : drop,
                established : accept,
                related : accept,
                new : jump forward-allow,
                untracked : jump forward-allow,
              }

            }

            chain forward-allow {

              icmpv6 type != { router-renumbering, 139 } accept comment "Accept all ICMPv6 messages except renumbering and node information queries (type 139).  See RFC 4890, section 4.3."

              ct status dnat accept comment "allow port forward"

              ${cfg.extraForwardRules}

            }
          ''}
        '';

      };

    };
}
