{ self, ... }:
{
  nixpkgs.overlays = [
    (pkgs: _pkgs': {
      nushellWrapped = pkgs.callPackage "${self}/pkgs/nushell-wrapped.nix" {
        libraryPath = "${self}/kit/nu";
      };
    })
  ];
}
