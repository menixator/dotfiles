{ config, ... }: {
  programs.ssh = {
    matchBlocks =
      let pandora = config.hush.pandora;
      in
      {
        "${pandora.sshMatchStanza}" = {
          identityFile = "~/.ssh/id_ed25519";
          identitiesOnly = true;

          hostname = pandora.fqdn;
          user = pandora.sshUser;
          port = 23;

          extraOptions = {
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };
        };
      };
  };
}
