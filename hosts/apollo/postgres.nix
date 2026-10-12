{ pkgs, bleeding, ... }:
{
  services.postgresql = {
    enable = true;
    settings.port = 5432;
    ensureDatabases = [
      "jellyseerr"
    ];
    enableTCPIP = true;
    package = bleeding.legacyPackages.${pkgs.stdenv.hostPlatform.system}.postgresql;
    ensureUsers = [
      {
        name = "jellyseerr";
        ensureDBOwnership = true;
      }
    ];
    authentication = pkgs.lib.mkOverride 10 ''
      local all all trust
      host  all all 127.0.0.1/32 trust
      host  all all ::1/128      trust
    '';
  };
}
