# FIXME: this is probably obsolete according to https://github.com/NixOS/nixpkgs/pull/424061
_: {
  perSystem = { pkgs, ... }: {
    overlayAttrs = {
      jellyfin-ffmpeg = pkgs.jellyfin-ffmpeg.override {
        ffmpeg_7-full = pkgs.ffmpeg_7-full.override {
          withMfx = false;
          withVpl = true;
        };
      };
    };
  };
}
