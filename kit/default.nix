{ lib, pkgs, ... }:
{
  ansi = import ./ansi.nix { inherit lib; };
  formats = import ./formats {
    inherit lib;
    inherit pkgs;
  };
}
