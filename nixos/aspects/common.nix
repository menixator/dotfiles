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

      self.aspects.nixos.common.polkit
      self.aspects.nixos.common.deploy
      self.aspects.nixos.common.wireshark-cli
      self.aspects.nixos.common.wireguard-netns
      self.aspects.nixos.common.openssh
      self.aspects.nixos.common.fonts
      self.aspects.nixos.common.firewall
      self.aspects.nixos.common.nixd
      self.aspects.nixos.common.user-menixator
      self.aspects.nixos.common.sops
    ];
  };
}
