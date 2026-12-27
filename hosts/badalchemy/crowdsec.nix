{
  flake.aspects.nixos.badalchemy.crowdsec = _: {
    services.crowdsec = {
      enable = true;
      readOnlyPaths = [ "/var/log/nginx" ];
      hub.collections = [
        "crowdsecurity/linux"
        "crowdsecurity/sshd"
        "crowdsecurity/base-http-scenarios"
        "crowdsecurity/nginx"
      ];
      settings = {
        config = {
          api.server.listen_uri = "127.0.0.1:4040";
          prometheus.enabled = true;
        };
        acquisitions = [
          {
            source = "journalctl";
            journalctl_filter = [ "_SYSTEMD_UNIT=sshd.service" ];
            labels.type = "syslog";
          }
          {
            filenames = [ "/var/log/nginx/*.log" ];
            labels.type = "nginx";
          }
        ];
      };
    };

    services.crowdsec-firewall-bouncer.enable = true;
  };
}
