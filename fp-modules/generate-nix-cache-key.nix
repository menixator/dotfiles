# TODO: turn it into an actual module with knobs
{
  flake.modules.nixos.generate-nix-cache-key =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    # proxmox containers do not get a hostname if its managed by proxmox
    lib.mkIf (config.networking.hostName != "") {
      systemd.services.generate-nix-cache-key = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig.Type = "oneshot";
        path = [ pkgs.nix ];
        script = ''
          [[ -f /etc/nix/private-key ]] && exit
          nix-store --generate-binary-cache-key ${config.networking.hostName}-1 /etc/nix/private-key /etc/nix/public-key
        '';
      };

      nix.settings = {
        secret-key-files = "/etc/nix/private-key";
      };
    };
}
