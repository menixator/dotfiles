{ lib, pkgs, ... }:
{
  javaProperties = import ./java-properties.nix {
    inherit lib;
    inherit pkgs;
  };
}
