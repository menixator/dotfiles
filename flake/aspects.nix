{
  lib,
  flake-parts,
  moduleLocation,
  ...
}:

let
  inherit (lib) mapAttrs mkOption types;

  mkAspect = class: path: module: {
    _class = class;
    _file = "${toString moduleLocation}#aspects.${path}";
    imports = [ module ];
  };

  mkAspectNamespace =
    class: namespace:
    mkOption {
      type = types.lazyAttrsOf types.deferredModule;
      default = { };

      apply = aspects: mapAttrs (name: module: mkAspect class "${namespace}.${name}" module) aspects;

      description = ''
        Reusable ${class} aspects.
      '';
    };

in
{
  options.flake = flake-parts.lib.mkSubmoduleOptions {
    aspects = mkOption {
      type = types.submodule {
        options = {
          nixos = mkAspectNamespace "nixos" "nixos";
          home = mkAspectNamespace "homeManager" "home";
        };
      };

      default = { };

      description = ''
        Reusable NixOS and Home Manager aspects.
      '';
    };
  };
}
