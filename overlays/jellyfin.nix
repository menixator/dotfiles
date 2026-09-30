{ inputs, ... }:
{
  nixpkgs.overlays = [
    (_final: prev: {
      jellyfin-ffmpeg = prev.jellyfin-ffmpeg.override {
        ffmpeg_7-full = prev.ffmpeg_7-full.override {
          withMfx = false;
          withVpl = true;
        };
      };
    })
  ];
}
