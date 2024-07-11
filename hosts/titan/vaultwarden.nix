{ lib, pkgs, config, ... }:
let
  fqdn = "vault.${config.hush.primarySLD}";
  host = "127.0.0.1";
  port = 10001;
in
{

  security.acme.primaryEntries = [{ inherit fqdn; publicized = false; }];

  services.nginx.virtualHosts."${fqdn}" = {
    forceSSL = true;
    useACMEHost = fqdn;
    locations."/" = { proxyPass = "http://${host}:${toString port}"; };
  };

  services.vaultwarden = {
    enable = true;
    config = {
      domain = "https://${fqdn}";
      signupsAllowed = true;
      rocketAddress = host;
      rocketPort = port;
      rocketLog = "critical";
      # rocket's TLS is considered immature and it is recommended to use something
      # else to terminate the TLS like nginx
      #rocketTLS = ''
      #  {certs="/run/secrets/vaultwarden/cert",key="/run/secrets/vaultwarden/key"}
      #'';
    };
    dbBackend = "sqlite";
  };

  systemd.services.vaultwarden.environment.NODE_ENV = "/";
}
