{
  flake.aspects.nixos.common.openssh = { lib, ... }: {
    # Enable the OpenSSH daemon.
    services.openssh = {
      enable = true;

      #permitRootLogin = "no";
      #passwordAuthentication = false;

      settings = {
        PermitRootLogin = lib.mkDefault "no";
        PasswordAuthentication = lib.mkDefault false;
        KbdInteractiveAuthentication = lib.mkDefault false;
      };
    };
  };
}
