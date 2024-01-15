{ pkgs, ... }: {
  imports = [
  ];

  services.postgresql = {
    enable = true;
    ensureDatabases = [ "firefly" "vaultwarden" ];
    #package = pkgs.postgresql ;
    ensureUsers = [
      {
        name = "menixator";
      }

      {
        name = "firefly";
      }
    ];
    #authentication = pkgs.lib.mkOverride 10 ''
    #  #local               database   user        auth-method [auth-options]
    #  local               all         postgres    trust

    #  #local               database   user        auth-method [auth-options]
    #  local               all         menixator  scram-sha-256

    #  #local               database   user      auth-method [auth-options]
    #  local               firefly     firefly   scram-sha-256

    #'';
  };
}
