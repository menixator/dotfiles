{
  flake.aspects.nixos.common.user-fallenbagel =
    { pkgs, ... }:
    {
      users.users.fallenbagel = {
        isNormalUser = true;
        extraGroups = [
          "wheel"
          "wireshark"
        ]; # Enable ‘sudo’ for the user.
        shell = with pkgs; fish;
        packages = with pkgs; [ ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA89rp4SFyRTgoSFy0FLxmYAehUwQh6N7mVn4z1ERXji fallenbagel@MSI"
        ];
      };
    };
}
