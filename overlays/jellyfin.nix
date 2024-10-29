_: {

  nixpkgs.overlays = [
    (_final: prev: {
      jellyfin-ffmpeg = prev.jellyfin-ffmpeg.override {
        ffmpeg_6-full = prev.ffmpeg_6-full.override {
          withMfx = false;
          withVpl = true;
        };
      };
    })
  ];
}
