{ pkgs, lib, config, ... }: {
  # Rclone mount
  systemd.services.rclone =
    let
      mountPath = "/mnt/nuvaas-gdrive";
      remoteName = "nuvaas-gdrive-crypt";
      cacheDir = "/mnt/data/rclone-cache";
    in
    {
      enable = true;
      description = "Rclone Mount Service";
      unitConfig = {
        Type = "notify z";
        After = "network-online.target";
        StartLimitIntervalSec = 60;
      };

      serviceConfig = {
        ExecStart =

          lib.concatStringsSep " " [
            "${pkgs.rclone}/bin/rclone mount"
            "--config=/home/menixator/.config/rclone/rclone.conf"
            "--log-level=INFO"
            #"--log-file=/mnt/rclone/logs/rclone-mount.log"
            "--umask=0"
            #"--gid=${config.users.groups."${config.users.users.jellyfin.group}".gid}"
            #"--uid=${config.users.users.jellyfin.uid}"
            "--allow-other"
            "--timeout=1h"
            "--poll-interval=15s"
            "--dir-cache-time=1000h"
            "--cache-dir=${cacheDir}"
            "--vfs-cache-mode=full"
            "--vfs-cache-max-size=5G"
            "--vfs-cache-max-age=12h"
            "${remoteName}: ${mountPath}"
          ];

        ExecStop = "${pkgs.fuse}/bin/fusermount -uz ${mountPath}";
        Restart = "on-abort";
        RestartSec = 5;
        #StartLimitInterval = "60s";
        StartLimitBurst = 3;
      };
      wantedBy = [ "multi-user.target" ];
    };
}
