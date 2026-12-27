{
  flake.aspects.nixos.apollo.pandora =
    { config, self, ... }:
    {
      sops.secrets."pandora/key" = {
        format = "binary";
        sopsFile = "${self}/secrets/pandora.key";
      };

      # using crypttab as fileSystems.<name>.encrypted option requires keyFile
      # to be accessible during boot. Not after
      environment.etc.crypttab.text = ''
        pandora UUID=d04249e7-3228-446c-9d23-296ee028cd16 ${config.sops.secrets."pandora/key".path} nofail
      '';

      fileSystems."/mnt/pandora" = {
        device = "/dev/disk/by-label/PANDORA";
        fsType = "ext4";
        options = [
          "defaults"
          "nofail"
        ];
      };
    };
}
