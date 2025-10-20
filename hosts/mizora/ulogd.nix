{ self, pkgs, ... }:
{
  imports = [ "${self}/overlays/ulogd.nix" ];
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

        ];
        stack = [
          "log1:NFLOG,base1:BASE,ifi1:IFINDEX,ip2str1:IP2STR,mac2str1:HWHDR,json1:JSON"
        ];

      };
      log1 = {
        group = 2;
      };

      json1 = {
        sync = 1;
        mode = "syslog";
        syslog_ident = "based";
      };
    };
  };
}
