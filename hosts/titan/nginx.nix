_: {
  services.nginx = {
    enable = true;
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
