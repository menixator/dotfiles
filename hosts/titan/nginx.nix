{ config, pkgs, ... }: {
  services.nginx =
    {
      # Reload nginx when configuration file changes (instead of restart). The
      # configuration file is exposed at /etc/nginx/nginx.conf. See also
      # systemd.services.*.restartIfChanged.
      enableReload = true;
      enable = true;
      virtualHosts =
        {
          "_" = {
            rejectSSL = true;
            extraConfig = ''
              return 444;
            '';
          };
        };
    };
}
