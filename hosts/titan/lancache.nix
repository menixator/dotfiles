{
  lib,
  lancache,
  config,
  pkgs,
  ...
}:
with builtins;
let
  lancacheServerIp = "192.168.100.3";
in
{
  imports = [ lancache.nixosModules.default ];

  services.adguardhome.settings.dns.rewrites =
    map
      (domain: {
        inherit domain;
        answer = lancacheServerIp;
      })
      (
        lib.pipe config.services.lancache.domainIndex [
          (map (entry: entry.domains))
          lib.flatten
        ]
      );

  # https://blog.karssen.org/2022/05/19/getting-smart-information-from-a-seagate-expansion-portable-drive/
  # Enable S.M.A.R.T. support on the external disk.
  boot.kernelParams =
    let
      storageId = "0bc2:231a";
    in
    [
      "usb-storage.quirks=${storageId}:u"
      "usbcore.quirks=${storageId}:u"
    ];

  services.lancache = {
    enable = true;
    cacheLocation = "/mnt/aphrodite/lancache";
    # TODO: test out with location that does not exist
    logPrefix = "/var/log/nginx/lancache";
    cacheDiskSize = "3000g";
    listenAddress = lancacheServerIp;
  };

  services.nginx =
    let
      nginx = pkgs.nginx.overrideAttrs (old: {
        configureFlags = old.configureFlags ++ [ "--with-http_slice_module" ];
      });
    in
    {
      package = nginx;
    };
}
