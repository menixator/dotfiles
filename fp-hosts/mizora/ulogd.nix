{
  flake.aspects.nixos.mizora.ulogd =
    { pkgs, ... }:
    {
      networking.firewall.logRefusedPackets = true;
      networking.firewall.logReversePathDrops = true;
      networking.firewall.logRefusedUnicastsOnly = false;

      networking.firewall.logging = {
        rpfilter = {
          prefix = "packet dropped by rpfilter";
          group = 2;
        };

        connections = {
          prefix = "connection refused";
          group = 2;
        };

        unicasts = {
          prefix = "unicast refused";
          group = 2;
        };

        multicasts = {
          prefix = "multicast refused";
          group = 2;
        };

        broadcasts = {
          prefix = "broadcast refused";
          group = 2;
        };
      };

      services.ulogd = {
        enable = true;
        settings = {
          global = {
            logfile = "/var/log/ulogd.log";
            plugin = [
              "${pkgs.ulogd}/lib/ulogd/ulogd_inppkt_NFLOG.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_filter_IFINDEX.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_filter_IP2STR.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_filter_HWHDR.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_raw2packet_BASE.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_output_JSON.so"

              "${pkgs.ulogd}/lib/ulogd/ulogd_inpflow_NFCT.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_filter_PRINTFLOW.so"
              "${pkgs.ulogd}/lib/ulogd/ulogd_output_LOGEMU.so"
            ];
            stack = [
              "log1:NFLOG,base1:BASE,ifi1:IFINDEX,ip2str1:IP2STR,mac2str1:HWHDR,json1:JSON"

              "ct1:NFCT,ip2str1:IP2STR,json2:JSON"
              #"ct1:NFCT,ip2str1:IP2STR,json2:JSON"
            ];

          };

          emu1 = {
            file = "/tmp/ct.log";
            sync = 1;
          };
          ct1 = {
            #netlink_socket_buffer_size=217088
            #netlink_socket_buffer_maxsize=1085440
            #netlink_resync_timeout=60 # seconds to wait to perform resynchronization
            #pollinterval=10 # use poll-based logging instead of event-driven
            # If pollinterval is not set, NFCT plugin will work in event mode
            # In this case, you can use the following filters on events:
            #accept_src_filter=192.168.1.0/24,1:2::/64 # source ip of connection must belong to these networks
            #accept_dst_filter=192.168.1.0/24 # destination ip of connection must belong to these networks
            #accept_proto_filter=tcp,sctp # layer 4 proto of connections
          };
          log1 = {
            group = 2;
          };

          json2 = {
            mode = "syslog";
            syslog_ident = "connection";
          };

          json1 = {
            mode = "syslog";
            syslog_ident = "nixos-firewall";
          };
        };
      };
    };
}
