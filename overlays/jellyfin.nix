{ self, pkgs, ... }:
{
  nixpkgs.overlays =
    let
      onevpl = pkgs.callPackage (import "${self}/pkgs/onevpl.nix") { };
    in
    [
      (final: prev: {
        jellyfin-ffmpeg = prev.jellyfin-ffmpeg.overrideAttrs (
          _finalAttrs: prevAttrs: {
            # keep the version as it is but append -with-libvpl to it
            version = prevAttrs.version + "-with-libvpl";
            buildInputs = prevAttrs.buildInputs ++ [ onevpl ];
            configureFlags = (final.lib.lists.remove "--enable-libmfx" prevAttrs.configureFlags) ++ [
              "--enable-libvpl"
            ];
          }
        );

        jellyfin = prev.jellyfin.override { ffmpeg = final.jellyfin-ffmpeg; };
      })
    ];
}
