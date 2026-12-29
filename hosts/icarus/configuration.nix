{
  flake.aspects.nixos.icarus.configuration =
    { modulesPath, self, ... }:
    {
      imports = [
        (modulesPath + "/virtualisation/proxmox-lxc.nix")
        self.aspects.nixos.icarus.caesar
      ];
      # turn off man pages
      documentation.man.enable = false;

      deploy.nodeConfig = {
        hostname = "icarus";
      };

      nix.settings = {
        sandbox = false;
      };
      proxmoxLXC = {
        manageNetwork = false;
        privileged = false;
      };
      security.pam.services.sshd.allowNullPassword = true;
      services.openssh = {
        enable = true;
        openFirewall = true;
        settings = {
          PermitRootLogin = "yes";
          PasswordAuthentication = true;
          PermitEmptyPasswords = "yes";
        };
      };

      system.stateVersion = "24.11";
    };
}
