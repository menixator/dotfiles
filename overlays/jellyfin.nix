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
      inherit (inputs.jellyfin-pkgs.legacyPackages.${prev.system})
        jellyfin
        jellyfin-web
        ;
    })
  ];
}
