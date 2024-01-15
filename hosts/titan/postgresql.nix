{ pkgs, ... }: {
  monfig.services.postgresql = {
    enable = true;
    ensureDatabases = [ "firefly" "vaultwarden" ];
    ensureUsers = [
      {
        name = "menixator";
      }

      {
        name = "firefly";
      }
    ];
    authentication = ''
      #local               database   user        auth-method [auth-options]
      #local               all         menixator  pam

      #local               database   user      auth-method [auth-options]
      local               firefly     firefly   scram-sha-256

      # host                database  user  IP-address  IP-mask      auth-method  [auth-options]
      local               firefly     firefly   127.0.0.1/32  scram-sha-256

    '';
  };
}
