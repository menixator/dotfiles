{ pkgs, config, ... }:
{
  virtualisation.oci-containers.backend = "podman";

  virtualisation.oci-containers.containers = {
    statping = {
      image = "adamboutcher/statping-ng:latest";
      ports = [ "127.0.0.1:10000:8080" ];
      environment = {
        TZ = "${config.time.timeZone}";
      };
    };
  };
}
