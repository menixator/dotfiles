{
  flake.aspects.home.common.deploy-ssh =
    { lib, self, ... }:
    let
      # find the config option by respecting the order
      # https://github.com/serokell/deploy-rs?tab=readme-ov-file#generic-options
      findDeployConfig =
        nodeName: profileName: configOption:
        lib.pipe
          [
            (lib.attrByPath [
              "deploy"
              "nodes"
              nodeName
              "profiles"
              profileName
              configOption
            ] null self)
            (lib.attrByPath [
              "deploy"
              "nodes"
              nodeName
              configOption
            ] null self)
            (lib.attrByPath [
              "deploy"
              configOption
            ] null self)
          ]
          [
            (builtins.filter (v: v != null))
            (v: if v == [ ] then null else builtins.head v)
          ];
    in
    {
      programs.ssh.settings = lib.attrsets.mapAttrs' (
        name: _node:
        # TODO: if this is not defined?
        let
          sshUser = findDeployConfig name "system" "sshUser";
          tagName = "deploy-${name}";
        in
        lib.attrsets.nameValuePair tagName {
          header = "Match User deploy OriginalHost ${name}";
          # TODO: hostname
          # Hostname(`deploy.nodes.${hostname}.hostname === hostname`) by default does not have the TLD
          # So this relies on the base ssh configs
          # hostname = "${config.hush.badalchemy.ip}";
          user = sshUser;
          identityFile = "~/.ssh/id_deploy";
          identitiesOnly = true;
          PubkeyAuthentication = "yes";
          AddKeysToAgent = "yes";
        }
      ) self.deploy.nodes;
    };
}
