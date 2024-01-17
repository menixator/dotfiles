{ lib, pkgs, config, ... }: {

  services.vaultwarden = {
    enable = true;
    config = {
      domain = "https://vaultwarden.${config.hush.primarySLD}";
      signupsAllowed = true;
      rocketAddress = "127.0.0.1";
      rocketPort = 10001;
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
