_: {
  flake.nixosAspects.common = { self, ... }: {
    imports = [
      self.overlays.nushell-wrapped
    ];
  };
}
