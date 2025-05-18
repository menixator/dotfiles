{ bleeding, ... }:
{
  nixpkgs.overlays = [
    (final: _prev: {
      inherit (bleeding.legacyPackages.${final.system}) nushell;
      inherit (bleeding.legacyPackages.${final.system}) nushellPlugins;
    })
  ];
}
