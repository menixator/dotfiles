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

      # these are not really modules
      self.nixosModules.nginx-null-cert
      self.nixosModules.generate-nix-cache-key

      self.aspects.nixos.polkit
      self.aspects.nixos.deploy
      self.aspects.nixos.wireshark-cli

    ];
  };
}
