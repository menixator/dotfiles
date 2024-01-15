{ pkgs, lib, ... }: {
  services.jellyfin = {
    enable = true;
    #package = jellyfin;
    #cacheDir = "/mnt/data/jellyfin/cache";
    #stateDir = "/mnt/data/jellyfin/data";
  };

  services.radarr = { enable = true; };

  services.sonarr = { enable = true; };

  #services.bazarr = { enable = true; };

  systemd.services.qbittorrent = {
    enable = true;
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.qbittorrent-nox}/bin/qbittorrent-nox";
    };
    wantedBy = [ "multi-user.target" ];
  };

}
