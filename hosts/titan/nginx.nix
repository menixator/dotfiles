_: {
  services.nginx = {
    enable = true;
    # Reload nginx when configuration file changes (instead of restart). The
    # configuration file is exposed at /etc/nginx/nginx.conf. See also
    # systemd.services.*.restartIfChanged.
    enableReload = true;
    virtualHosts = {
      "_" = {
        rejectSSL = true;
        extraConfig = ''
          return 444;
        '';
      };
    };
  };

  services.nginx.defaultListenAddresses = [ "192.168.100.2" ];
  users.users.nginx.extraGroups = [ "storage" ];
}
