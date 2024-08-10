{ config, ... }:
let
  fqdn = "accounts.${config.hush.secondarySLD}";
  host = "127.0.0.1";
  # Can only be changed through UI.
  port = 8056;
  addr = "${host}:${toString port}";
in
{
  # jfa-go
  virtualisation.oci-containers.containers."jfa" = {
    image = "hrfee/jfa-go";
    extraOptions = [
      "--ip=10.88.0.3"
      "--add-host=host.docker.internal:127.0.0.1"
    ];
    volumes = [
      "/mnt/data/config/jfa:/data"
      "/mnt/data/config/jellyfin:/jf"
      "/etc/localtime:/etc/localtime:ro"
    ];
    ports = [ "${addr}:${toString port}" ];
  };

  systemd.services."podman-jfa".aliases = [ "jfa.service" ];

  security.acme.secondaryEntries = [
    {
      inherit fqdn;
      publicized = true;
    }
  ];

  services.nginx.virtualHosts."${fqdn}" = {
    listenAddresses = [
      config.hush.apollo.ip
      host
    ];

    forceSSL = true;
    useACMEHost = fqdn;

    locations."/" = {
      proxyPass = "http://${addr}";
      extraConfig = ''
        http2_push_preload on;
        proxy_set_header Referer $http_referer;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Real-Port $remote_port;
        proxy_set_header X-Forwarded-Host $host:$remote_port;
        proxy_set_header X-Forwarded-Server $host;
        proxy_set_header X-Forwarded-Port $remote_port;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
      '';
    };
  };
}
