{
  flake.aspects.nixos.apollo.hestia =
    { config, self, ... }:
    let
      mediaGid = 992;
    in
    {
      users.groups.media = {
        gid = mediaGid;
      };

      /*
        fileSystems."/mnt/hestia" = {
          device = "/dev/disk/by-label/HESTIA";
          fsType = "ext4";
          options = [
            "defaults"
            "nofail"
          ];
        };
      */

      sops.secrets."hestia/key" = {
        format = "binary";
        sopsFile = "${self}/secrets/hestia.key";
      };

      # using crypttab as fileSystems.<name>.encrypted option requires keyFile
      # to be accessible during boot. Not after
      environment.etc.crypttab.text = ''
        hestia UUID=1159c480-25e3-4dcc-ac86-1950161a800b ${config.sops.secrets."hestia/key".path} nofail
      '';

      fileSystems."/mnt/hestia" = {
        device = "/dev/disk/by-label/HESTIA";
        fsType = "ext4";
        options = [
          "defaults"
          "nofail"
        ];
      };
    };
}
