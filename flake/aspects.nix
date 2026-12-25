{
  lib,
  inputs,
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
      type = types.lazyAttrsOf (types.lazyAttrsOf types.deferredModule);

      default = { };

      apply =
        scopes:
        mapAttrs (
          scope: aspects:
          mapAttrs (name: module: mkAspect class "${namespace}.${scope}.${name}" module) aspects
        ) scopes;

      description = ''
        Reusable ${class} aspects organized by scope.
        Scopes can be common or hostname-specific.
      '';
    };

in
{
  options.flake = inputs.flake-parts.lib.mkSubmoduleOptions {
    aspects = mkOption {
      type = types.submodule {
        options = {
          nixos = mkAspectNamespace "nixos" "nixos";
          home = mkAspectNamespace "homeManager" "home";
        };
      };

      default = { };
    };
  };
}
