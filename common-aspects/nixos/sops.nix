{
  flake.aspects.nixos.common.sops = {
    sops = {
      #defaultSopsFile = ../../secrets.yaml;
      #age.keyFile = /home/menixator/.config/sops/age/key.txt;
      age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    };
  };
}
