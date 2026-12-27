_: {
  flake.aspects.nixos.common.deploy =
    {
      lib,
      meta,
      self,
      ...
    }:
    {

      imports = [ self.modules.nixos.deploy ];

      config = lib.mkIf meta.isRemote {

        users.users.deploy = {
          isNormalUser = true;
          group = "deployers";
          # TODO: separate key for deployments
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOv0rNChgXmq/VuHW5uaztygrm2iep3Lyhdgfm7e1cPE menixator@artemis#deploy"
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA89rp4SFyRTgoSFy0FLxmYAehUwQh6N7mVn4z1ERXji fallenbagel"
          ];
        };

        # trust user deploy to add binary caches
        nix.settings.trusted-users = [ "deploy" ];

        # create the deployers user
        users.groups.deployers = { };

        security.sudo.extraRules = [
          {
            users = [ "deploy" ];
            commands = [
              {
                command = "ALL";
                options = [ "NOPASSWD" ];
              }
            ];
          }
        ];

        deploy.nodeConfig = {
          sshUser = lib.mkDefault "deploy";
          remoteBuild = lib.mkDefault meta.isRemote;
          # These two will get overridden for home-manager profiles
          user = lib.mkDefault "root";
          tempPath = lib.mkDefault "/home/deploy/";
          fastConnection = lib.mkDefault true;
          # TODO: extract this out to a "tag" option?
          # and prevent adding tags to this?
          sshOpts = lib.mkDefault [ ];
        };
      };
    };
}
