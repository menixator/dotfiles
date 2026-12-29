{
  # This module allows redirecting tcp/udp traffic to an arbitrary port
  # without relying on redirect which requires you to turn on ip forwarding
  # TODO: cant we just do a postrouting hook
  # TODO: ipv6
  # TODO: dummyMark could be skipped since xray sets a fwmark for each connection
  flake.modules.nixos.tproxy =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    with lib;
    let
      ipv4Address = types.str // {
        description = "ipv4 address";
        check =
          str:
          let
            match = builtins.match "([0-9]{1,3})\\.([0-9]{1,3})\\.([0-9]{1,3})\\.([0-9]{1,3})" str;
          in
          if match == null then false else builtins.all (x: x >= 0 && x <= 255) (map lib.toInt match);
      };
    in
    {
      options = {
        services.tproxy = {
          enable = mkOption {
            type = types.bool;
            default = false;
            description = ''
              Whether to tproxy all the traffic to a server listening on a port
            '';
          };

          # TODO
          #excludeIps = [];
          #includeIps = [];

          excludePrivateTraffic = mkOption {
            type = types.bool;
            default = true;
            description = ''
              Whether to exclude traffic destined to private ip ranges
            '';
          };

          # Something to check out:
          # https://github.com/fwmark/registry

          excludeMarks = mkOption {
            type = types.listOf types.ints.u32;
            description = ''
              The netfilter fwmarks that will be excluded from tproxying. Your
              application is responsible for marking the packets it (may) produce.
              If your tproxy host is on a different machine, it is upto you to mark
              the packets as they enter the machine as fwmarks are only accessible
              on the machine that marked the packet.
            '';
          };

          preRules = mkOption {
            type = types.lines;
            default = "";
          };

          dummyTableId = mkOption {
            # TODO: confirm that table ids cannot be >2^32-1
            type = types.ints.u32;
            default = 100;
            description = ''
              The dummy table id that will be used to trick the system into
              throwing the packets generated on the system into the pre-routing
              hook. Transparent proxying only works on the pre-routing chain and
              packets that hit the default routing table do not get processed by
              it.
            '';
          };

          # services.tproxy.dummyMark = ..;
          dummyMark = mkOption {
            type = types.ints.u32;
            default = 1;
            description = ''
              The dummy firewall mark that is used to trick netfilter into routing locally generated packets.
            '';
          };
          # TODO: make this type unique
          # TODO: ipv6
          # TODO: make this into a list to give the ability to chain transparent proxies
          tcp = mkOption {
            description = "The ipv4 address and the port of the host to tproxy the tcp traffic to";
            type =
              with types;
              submodule {
                options = {
                  host = mkOption {
                    type = ipv4Address;
                    description = "The host to tproxy all the traffic to";
                    default = "127.0.0.1";
                  };
                  port = lib.mkOption {
                    type = lib.types.port;
                    default = 8080;
                  };
                };
              };
          };

          udp = mkOption {
            description = "The ipv4 address and the port of the host to tproxy the udp traffic to";
            type =
              with types;
              submodule {
                options = {
                  host = mkOption {
                    type = ipv4Address;
                    description = "The ip to tproxy all the traffic to";
                    default = "127.0.0.1";
                  };
                  port = lib.mkOption {
                    type = lib.types.port;
                    default = 8080;
                  };
                };
              };
          };
        };
      };

      config =
        let
          cfg = config.services.tproxy;
        in
        mkIf cfg.enable {
          #https://nixos.org/manual/nixos/stable/index.html#sec-assertions
          warnings =
            if !cfg.excludePrivateTraffic then
              [
                ''
                  You have disabled `excludePrivateTraffic`.
                  Make sure you have added proper rules to exclude traffic to your gateway as this might prevent you from reaching it
                ''
              ]
            else
              [ ];
          assertions = [
            {
              assertion = cfg.dummyMark != null;
              message = ''
                `dummyMark` cannot be null
              '';
            }
            {
              assertion = !(builtins.elem cfg.dummyMark cfg.excludeMarks);
              message = "`dummyMark` should not be in the excludeMark";
            }
            {
              assertion = !(builtins.elem 0 cfg.excludeMarks);
              message = "`excludeMarks` cannot contain 0";
            }
            {
              assertion = cfg.dummyMark > 0;
              message = "`dummyMark` cannot be 0";
            }
            {
              assertion = cfg.tcp.host != "0.0.0.0";
              message = "`tcp.host` should be a distinct, assignable ip address";
            }
            {
              assertion = cfg.udp.host != "0.0.0.0";
              message = "`udp.host` should be a distinct, assignable ip address";
            }
            # TODO: port assertions
          ];
          systemd.services.tproxy =
            let
              inherit (cfg) preRules;
              dummyMark = builtins.toString cfg.dummyMark;
              dummyTableId = builtins.toString cfg.dummyTableId;

              excludeMarks =
                "{ " + (lib.strings.concatStringsSep ", " (map builtins.toString cfg.excludeMarks)) + " }";
              stopRules = pkgs.writeText "tproxy-stop-rules.nft" ''
                # A little trick to make sure that we are overriding the tproxy table if the
                # table exists, nft will do nothing. deleting it when it doesnt exist will
                # make nft kill the script
                table ip nixos-tproxy
                delete table ip nixos-tproxy
              '';

              startRules = pkgs.writeText "tproxy-start-rules.nft" ''
                include "${stopRules}"

                table ip nixos-tproxy {

                    set excluded {
                      type ipv4_addr
                      flags interval;

                      elements = {
                        10.0.0.0/8,
                        100.64.0.0/10,
                        127.0.0.0/8,
                        169.254.0.0/16,
                        172.16.0.0/12,
                        192.168.0.0/16,
                        224.0.0.0/4,
                        240.0.0.0/4,
                      };
                    } 

                    chain prerouting {
                      type filter hook prerouting priority mangle+1; policy accept;

                      ${lib.optionalString cfg.excludePrivateTraffic "ip daddr @excluded counter return"}
                      meta mark ${excludeMarks}  counter return
                      # preRules
                      ${preRules}

                      ${
                        let
                          hostPort = builtins.toString cfg.tcp.port;
                        in
                        "meta mark set ${dummyMark} counter ct mark set meta mark ip protocol tcp tproxy to ${cfg.tcp.host}:${hostPort}"
                      }
                      ${
                        let
                          hostPort = builtins.toString cfg.udp.port;
                        in
                        "meta mark set ${dummyMark} counter ct mark set meta mark ip protocol udp tproxy to ${cfg.udp.host}:${hostPort}"
                      }
                    }

                    chain output {
                      type route hook output priority mangle+1; policy accept;
                      ${lib.optionalString cfg.excludePrivateTraffic "ip daddr @excluded counter return"}

                      # preRules
                      ${preRules}

                      # do not let any packets that tproxy processed get mangled
                      meta mark ${excludeMarks} counter return

                       # tproxy only works in the prerouting hook? I think?
                       # setting the fwmark to ${dummyMark} so that the packet will
                       # hit prerouting hook when mark is set to ${dummyMark}, since
                       # we have added an `ip rule` to route any packets marked with
                       # `${dummyMark}` using the routing table ${dummyTableId}(which is empty). Since this packet is hitting a
                      # routing table, netfilter will trigger the pre-routing hook for it.

                      ip protocol tcp meta mark set ${dummyMark} counter
                      ip protocol udp meta mark set ${dummyMark} counter
                    }
                }

              '';
            in
            {
              description = "Transparent Proxying Setup";
              # NOTE: this is aliased
              after = [ "x.service" ];
              wantedBy = [ "multi-user.target" ];

              path = [
                pkgs.nftables
                pkgs.iproute2
              ];

              # FIXME: this module may also try to load kernel modules, but
              # containers don't have CAP_SYS_MODULE.  So the host system had
              # better have all necessary modules already loaded.
              unitConfig.ConditionCapability = "CAP_NET_ADMIN";
              unitConfig.DefaultDependencies = false;

              reloadIfChanged = true;
              preStart = ''
                ip route add local default dev lo table ${dummyTableId}
                ip rule add fwmark ${dummyMark} table ${dummyTableId}
              '';

              script = ''
                nft -f "${startRules}"
              '';

              reload = ''
                ip route delete local default dev lo table ${dummyTableId}
                ip rule del table ${dummyTableId}

                nft -f "${startRules}"

                ip route add local default dev lo table ${dummyTableId}
                ip rule add fwmark ${dummyMark} table ${dummyTableId}

              '';

              preStop = ''
                nft -f "${stopRules}"

                ip route delete local default dev lo table ${dummyTableId}
                ip rule del table ${dummyTableId}
              '';

              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
              };
            };
        };
    };
}
