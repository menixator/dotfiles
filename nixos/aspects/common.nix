_: {
  flake.aspects.common.base = { self, inputs, ... }: {
    imports = [
      inputs.sops.nixosModules.sops
      inputs.private.nixosModules.hush

      self.overlays.nushell-wrapped

      self.modules.nixos.acme-ext
      self.modules.nixos.tproxy
      self.modules.nixos.nginx-cloudflare-realips
      self.modules.nixos.global-registry

      # these are not really modules
      self.modules.nixos.nginx-null-cert
      self.modules.nixos.generate-nix-cache-key

      self.aspects.nixos.polkit
      self.aspects.nixos.deploy
      self.aspects.nixos.wireshark-cli
      self.aspects.nixos.wireguard-netns
      self.aspects.nixos.openssh
      self.aspects.nixos.fonts
      self.aspects.nixos.firewall
      self.aspects.nixos.nixd
      self.aspects.nixos.user-menixator
    ];
  };
}
