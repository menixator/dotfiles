_: {
  flake.nixosAspects.common = { self, inputs, ... }: {
    imports = [
      inputs.sops.nixosModules.sops
      inputs.private.nixosModules.hush

      self.overlays.nushell-wrapped

      self.nixosModules.acme-ext
      self.nixosModules.tproxy
      self.nixosModules.nginx-cloudflare-realips
      self.nixosModules.global-registry
      self.nixosModules.nginx-null-cert

      self.nixosAspects.polkit
      self.nixosAspects.deploy
      self.nixosAspects.wireshark-cli

    ];
  };
}
