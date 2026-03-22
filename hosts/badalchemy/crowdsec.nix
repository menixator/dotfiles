{
  pkgs,
  self,
  lib,
  config,
  ...
}:

let
  firewallBouncerName = "fw-bouncer";
  envFile = config.sops.secrets."crowdsec.env".path;

  host = "127.0.0.1";
  port = 4040;
  addr = "${host}:${toString port}";
in

{
  disabledModules = [
    "services/security/crowdsec-firewall-bouncer.nix"
    "services/security/crowdsec.nix"
  ];

  imports = [
    "${self}/overlays/nushell.nix"
    "${self}/overlays/crowdsec.nix"
    "${self}/modules/crowdsec/crowdsec.nix"
    "${self}/modules/crowdsec/fw-bouncer.nix"
  ];

  sops.secrets."crowdsec.env" = {
    format = "dotenv";
    sopsFile = "${self}/secrets/crowdsec.env";
  };

  services.crowdsec = {
    enable = true;
    package = pkgs.crowdsec;
    #enrollKeyFile = "/path/to/enroll-key";
    settings = {
      api.server = {
        enable = true;
        listen_uri = "${addr}";
      };
      prometheus.enabled = true;
    };

    allowLocalJournalAccess = true;
    collections = map (name: pkgs.crowdsecPackages.collections.${name}) [
      "crowdsecurity/linux"
      "crowdsecurity/sshd"
      # base-http-scenarios requires stuff from sec-lists
      "crowdsecurity/base-http-scenarios"
      "crowdsecurity/nginx"
    ];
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

  systemd.services.crowdsec.serviceConfig.ReadOnlyPaths = [ "/var/log/nginx" ];

  systemd.services.crowdsec.serviceConfig.EnvironmentFile = [ envFile ];

  systemd.services.crowdsec.serviceConfig.ExecStartPost =
    let
      bouncerName = lib.escapeShellArg firewallBouncerName;
      script = pkgs.writeShellScript "register-bouncer.sh" ''
        if ! cscli bouncers list | grep -q ${bouncerName}; then
          cscli bouncers add ${bouncerName} --key $CROWDSEC_API_KEY
        fi
      '';
    in
    [ script ];

  services.crowdsec-firewall-bouncer = {
    enable = true;
    package = pkgs.crowdsec-firewall-bouncer;
    settings = {
      api_key = "\${CROWDSEC_API_KEY}";
      api_url = "http://${addr}";

      log_mode = "stdout";
      mode = "nftables";
      update_frequency = "10s";
      deny_action = "DROP";
      blacklists_ipv4 = "blacklist";
      blacklists_ipv6 = "blacklist_v6";

      nftables = {

        # crowdsec-firewall-bouncer does not support the inet table type
        # https://github.com/crowdsecurity/cs-firewall-bouncer/issues/153
        ipv4 = {
          enabled = true;
          set-only = false;
          table = "crowdsec";
          chain = "crowdsec-chain";
          priority = -10;
        };
        ipv6 = {
          enabled = true;
          set-only = false;
          table = "crowdsec6";
          chain = "crowdsec6-chain";
          priority = -10;
        };
      };

    };
  };
  systemd.services.crowdsec-firewall-bouncer = {

    serviceConfig.EnvironmentFile = [ envFile ];
    requires = [ "crowdsec.service" ];
    after = [ "crowdsec.service" ];
  };

}
