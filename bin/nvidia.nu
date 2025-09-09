#!/usr/bin/env nu
# given a flake reference prints the nvidia driver versions attached to it

export def main [ $installable: string ] {
  $env.INSTALLABLE = $installable

  let expr = r#'
  let 
    nixpkgs = builtins.getEnv "INSTALLABLE" |> builtins.getFlake;
    pkgs = import nixpkgs { system = builtins.currentSystem; config = { allowUnfree = true; nvidia.acceptLicense = true; allowBroken = true;}; };
    nvidia = pkgs.linuxPackages.nvidiaPackages;
  in 
    nixpkgs.lib.genAttrs
    [
    "beta"
    #"dc"
    #"dc_535"
    #"dc_565"
    "latest"
    #"legacy_340"
    #"legacy_390"
    #"legacy_470"
    #"legacy_535"
    "stable"
    "vulkan_beta"
    "production"
    ]
    (version: nvidia.${version}.version)
  '#
  nix eval --impure --json --expr  $expr | from json
}
