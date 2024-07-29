{...}: {
  users.users.deploy = {
    isNormalUser = true;
    group = "deployers";
    # TODO: separate key for deployments
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB60KiQOL+YTfcM6OVEV5ycbJrmhhWhwrbtVeg5qLX6M menixator@artemis"
    ];
  };

  # trust user deploy to add binary caches
  nix.settings.trusted-users = ["deploy"];

  # create the deployers user
  users.groups.deployers = {};

  security.sudo.extraRules = [
    {
      groups = ["deployers"];
      commands = [
        {
          command = "ALL";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];
}
