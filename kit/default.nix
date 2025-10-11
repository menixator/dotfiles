{ lib, ... }:
{
  ansi = import ./ansi.nix { inherit lib; };
}
