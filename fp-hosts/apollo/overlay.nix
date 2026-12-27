{
  flake.aspects.nixos.apollo.overlay =
    { pkgs, self, ... }:
    let
      mediaPath = "/mnt/data/overlays/media";
    in
    {
      imports = [ "${self}/overlays/mergerfs.nix" ];
      # RW: (read/write) - Default behavior. Will be eligible in all policy categories.
      # RO: (read-only) - Will be excluded from create and action policies.
      #     Same as a read-only mounted filesystem would be (though faster to process).
      # NC: (no-create) - Will be excluded from create policies.
      # You can't create on that branch but you can change or delete.

      fileSystems."${mediaPath}/merged" = {
        device = "${mediaPath}/upper=RW:/mnt/pandora=NC:/mnt/hestia=NC";
        fsType = "fuse.mergerfs";
        options = [
          "rw"
          "allow_other"
          "func.getattr=newest"
          "category.action=all"
          # ff (first found). creates files on the first found path
          "category.create=ff"
          "minfreespace=20G"
          "cache.files=auto-full"
          "cache.writeback=true"
          "splice_move"
          "splice_read"
          "splice_write"
          "dropcacheonclose=true"
          "nofail"
          # disable fstrim for this mount
          "X-fstrim.notrim"
        ];
      };

      programs.fuse.userAllowOther = true;

      system.fsPackages = [ pkgs.mergerfs ];

      fileSystems."/mnt/cosmos" = {
        device = "/mnt/pandora:/mnt/hestia";
        fsType = "fuse.mergerfs";
        options = [
          "rw"
          "allow_other"
          "func.getattr=newest"
          "category.action=all"
          # ff (first found). creates files on the first found path
          "category.create=ff"
          "minfreespace=20G"
          "cache.files=auto-full"
          "cache.writeback=true"
          "splice_move"
          "splice_read"
          "splice_write"
          "dropcacheonclose=true"
          "nofail"
          # disable fstrim for this mount
          "X-fstrim.notrim"
        ];
      };
    };
}
