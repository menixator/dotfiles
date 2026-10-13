{ bleeding, ... }:
{
  nixpkgs.overlays = [
    (final: _prev: {
      inherit (bleeding.legacyPackages.${final.stdenv.hostPlatform.system}) nushell;
      inherit (bleeding.legacyPackages.${final.stdenv.hostPlatform.system}) nushellPlugins;
    })
  ];
}
