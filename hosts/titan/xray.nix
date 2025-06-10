{ config, ... }:
{

  services.xray = {
    enable = true;

    settings =
      let
        getTcObjectByName = iface: name: config.networking.interfaces.${iface}.qos.allObjectsMap.${name};
        fetchFirewallMark =
          name:
          let
            obj = getTcObjectByName "ifb00" name;
          in
          if obj.fwmark == null then
            throw "${obj.name} has no firewall mark associate with it"
          else
            obj.fwmark;

        createOutbound =
          {
            tag,
            firewallMark ? 2,
          }:
          {
            protocol = "freedom";
            settings = {
              domainStrategy = "AsIs";
            };
            streamSettings = {
              sockopt = {
                mark = firewallMark;
              };
            };
            inherit tag;
          };
      in
      {
        log = {
          loglevel = "debug";
        };

        inbounds = [
          {
            port = 12345;
            protocol = "dokodemo-door";
            settings = {
              followRedirect = true;
              network = "tcp,udp";
            };
            sniffing = {
              destOverride = [
                "http"
                "tls"
              ];
              enabled = true;
            };
            streamSettings = {
              sockopt = {
                tproxy = "tproxy";
              };
            };
            tag = "ingress";
          }
        ];

        outbounds = [
          {
            protocol = "freedom";
            settings = {
              domainStrategy = "AsIs";
            };
            streamSettings = {
              sockopt = {
                mark = fetchFirewallMark "download-general";
              };
            };
            tag = "raw";
          }

          (createOutbound {
            tag = "tcp-egress";
            firewallMark = fetchFirewallMark "download-general";
          })
          (createOutbound {
            tag = "udp-egress";
            firewallMark = fetchFirewallMark "download-general";
          })
          (createOutbound {
            tag = "high-priority-traffic";
            firewallMark = fetchFirewallMark "download-high-priority";
          })

          (createOutbound {
            tag = "real-time-traffic";
            firewallMark = 4;
          })
          (createOutbound {
            tag = "general-traffic";
            firewallMark = fetchFirewallMark "download-general";
          })
          (createOutbound {
            tag = "jellyfin-traffic";
            firewallMark = fetchFirewallMark "download-jellyfin";
          })
          (createOutbound {
            tag = "lancache-download";
            firewallMark = fetchFirewallMark "download-lancache";
          })

          {
            protocol = "blackhole";
            settings = {
              response = {
                type = "http";
              };
            };
            tag = "block";
          }
        ];
        routing = {
          domainStrategy = "IPIfNonMatch";
          rules = [
            # ssh
            {
              ip = [
                config.hush.badalchemy.ip
                config.hush.apollo.ip
              ];
              outboundTag = "raw";
              port = 22;
              type = "field";
            }
            # wireguard
            {
              ip = [ config.hush.apollo.ip ];
              outboundTag = "raw";
              port = 51820;
              type = "field";
            }
            {
              domain = [
                "domain:googlevideo.com"
                "domain:ttvnw.net"
              ];
              outboundTag = "jellyfin-traffic";
              type = "field";
            }
            {
              domain = [ "domain:steamcontent.com" ];
              protocol = [ "http" ];
              outboundTag = "lancache-download";
              type = "field";
            }
            # If xray instance somehow creates local packets, let them go directly.
            # Important for portals
            {
              ip = [ "geoip:private" ];
              outboundTag = "raw";
              type = "field";
            }

            # Fallthrough rules
            {
              network = "udp";
              outboundTag = "real-time-traffic";
              type = "field";
            }
            {
              outboundTag = "general-traffic";
              port = "0-65535";
              type = "field";
            }
          ];
        };

      };
  };
}
