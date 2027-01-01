{
  flake.aspects.nixos.common.nixd =
    {
      config,
      pkgs,
      lib,
      inputs,
      ...
    }:
    {
      nix = {
        package = pkgs.nixVersions.latest; # or versioned attributes like nixVersions.nix_2_8
        # This will add each flake input as a registry
        # To make nix3 commands consistent with your flake
        #registry = lib.mapAttrs (_: value: { flake = value; }) (
        #  lib.filterAttrs (
        #    key: value:
        #    !(builtins.elem key [
        #      "nixpkgs"
        #      "bleeding"
        #      # tack adds a functor to inputs
        #      "__functor"
        #    ])
        #    &&
        #      # tack stuff are not attributes? Right now I am just using them as a way to fetch non flakes
        #      # Will have to see about flakes
        #      # TODO: figure this out
        #      (builtins.typeOf value) == "set"
        #  ) inputs
        #);

        globalRegistry =
          let
            # nix does this really fucking annoying thing where it will claim the
            # nixpkgs key from the global registry. And you cant override it with
            # the system registry. It means that all the flakes you create with an
            # indirect reference to the `nixpkgs' registry entry is actually
            # pointing at nixpkgs-unstable, meaning whatever you build for it
            # usually gets fetched from cache. The best part about is, the nix3
            # commands like nix shell ... will actually use the system registry
            # instead of the global one for some reason. It's a mess.

            # But with this
            # nixpkgs, n= whatever nixpkgs this flake uses as an input
            # bleeding, b= bleeding
            # nixpkgs-unstable, u = actual unstable. Indirect reference so it will stay fresh.

            nixpkgs = {
              flake = inputs.nixpkgs;
            };

            bleeding = {
              flake = inputs.bleeding;
            };
            unstable = {
              to = {
                owner = "NixOS";
                ref = "nixpkgs-unstable";
                repo = "nixpkgs";
                type = "github";
              };
            };
          in

          {

            inherit nixpkgs;
            inherit bleeding;
            nixpkgs-unstable = unstable;

            # shorthands
            n = nixpkgs;
            b = bleeding;
            u = unstable;
          };

        # This will additionally add your inputs to the system's legacy channels
        # Making legacy nix commands consistent as well, awesome!
        nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;

        settings = {
          # Enable flakes and new 'nix' command
          # repl flake enables flake support for `nix-repl`
          experimental-features = [
            "nix-command"
            "flakes"
            "pipe-operators"
          ];
          # Deduplicate and optimize nix store
          auto-optimise-store = true;

          # disable the 'warning: Git tree '<path>' is dirty'
          warn-dirty = false;

          # https://nix.dev/manual/nix/latest/command-ref/conf-file#conf-use-xdg-base-directories
          use-xdg-base-directories = true;

          #nix-community.cachix.org is for nix community gh repos
          substituters = [
            "https://nix-community.cachix.org"
            "https://tweag-topiary.cachix.org"
          ];

          trusted-substituters = [
            "https://nix-community.cachix.org"
            "https://tweag-topiary.cachix.org"
          ];

          trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            "artemis-1:TOp0lzynwiU/+h+eRn+Q6m6nr0fTK9a9ihbdzkU1E9A="
            "tweag-topiary.cachix.org-1:8TKqya43LAfj4qNHnljLpuBnxAY/YwEBfzo3kzXxNY0="
          ];

        };
      };
    };
}
