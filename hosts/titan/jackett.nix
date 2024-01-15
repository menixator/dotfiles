{ pkgs, lib, ... }: {
  services.jackett = { enable = true; };

  services.nginx.virtualHosts = {
    "jackett.finolhu jackett" = {
      locations."/" = { proxyPass = "http://127.0.0.1:9117"; };
    };
  };
}
