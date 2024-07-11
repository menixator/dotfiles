{ config, pkgs, ... }: {
  services.nginx =
    {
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
