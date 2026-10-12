{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [
    (_final: _prev: {
      mergerfs = inputs.bleeding.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mergerfs;
    })
  ];
}
