{ config, ... }: {
  # jfa-go
  virtualisation.oci-containers.containers."jfa" = {
    image = "hrfee/jfa-go";
    extraOptions =
      [ "--ip=10.88.0.3" "--add-host=host.docker.internal:127.0.0.1" ];
    volumes = [
      "/mnt/data/config/jfa:/data"
      "/mnt/data/config/jellyfin:/jf"
      "/etc/localtime:/etc/localtime:ro"
    ];
    ports = [ "127.0.0.1:8056:8056" ];
  };

  systemd.services."podman-jfa".aliases = [ "jfa.service" ];
}
