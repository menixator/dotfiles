{ config, pkgs, ... }: {

  system.activationScripts.mkMediaNetwork =
    let
      podman = config.virtualisation.oci-containers.backend;
      podmanBin = "${pkgs.${podman}}/bin/${podman}";
    in
    ''
      ${podmanBin} network inspect media-network >/dev/null 2>&1 || ${podmanBin} network create media-network --subnet 172.20.0.1/16
    '';

  networking.firewall.preRefuseRules = ''
    # accept podman connections through firewall
    iifname "podman0" counter accept
  '';
}
