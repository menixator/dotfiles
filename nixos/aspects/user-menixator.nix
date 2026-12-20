{
  flake.aspects.nixos.common.user-menixator = { pkgs, ... }: {
    # Define a user account. Don't forget to set a password with ‘passwd’.
    users.users.menixator = {
      isNormalUser = true;
      shell = with pkgs; fish;
      # TODO: move wireshark to separate file
      extraGroups = [
        "wheel"
        "wireshark"
      ]; # Enable ‘sudo’ for the user.
      packages = with pkgs; [ ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB60KiQOL+YTfcM6OVEV5ycbJrmhhWhwrbtVeg5qLX6M menixator@artemis"
      ];
    };

  };
}
