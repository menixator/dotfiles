{
  flake.aspects.nixos.mizora.pi-compile = {
    # required to deploy to the pi
    #https://rbf.dev/blog/2020/05/custom-nixos-build-for-raspberry-pis/
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
    nix.settings.extra-platforms = [ "aarch64-linux" ];

  };
}
