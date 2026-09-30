{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [
    (_final: _prev: {
      mergerfs = inputs.bleeding.legacyPackages.${pkgs.system}.mergerfs;
    })
  ];
}
