{pkgs, ...}: {
  imports = [
  ];

  services.postgresql = {
    enable = true;
    ensureDatabases = ["firefly" "vaultwarden"];
    #package = pkgs.postgresql ;
    ensureUsers = [
      {
        name = "menixator";
      }
      {
        name = "firefly";
      }
    ];
  };
}
