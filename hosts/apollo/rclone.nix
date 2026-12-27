{
  flake.aspects.nixos.apollo.rclone =
    {
      pkgs,
      config,
      lib,
      self,
      ...
    }:
    {
      sops.secrets."hestia/password" = {
        format = "yaml";
        sopsFile = "${self}/secrets/hestia.yaml";
        owner = config.users.users.jellyfin.name;
        group = config.users.groups.media.name;
      };

      sops.secrets."hestia/salt" = {
        format = "yaml";
        sopsFile = "${self}/secrets/hestia.yaml";
        owner = config.users.users.jellyfin.name;
        group = config.users.groups.media.name;
      };

      # enable rclone
      environment.systemPackages = with pkgs; [
        mergerfs
        rclone
      ];

      environment.etc."rclone/rclone-hestia.conf" =
        let
          configFile =
            pkgs.writeText "rclone-config.conf"
              # ini
              ''
                [hestia-local]
                type = local

                [hestia-crypt]
                type = crypt
                remote = hestia-local:/mnt/hestia/data
              '';
        in
        {
          source = configFile;
        };

      systemd.services.rclone-hestia =
        let
          mountPath = "/mnt/rclone/hestia";
        in
        {
          enable = true;
          description = "Rclone Mount Hestia Drive Service";
          path = [
            pkgs.fuse3
            pkgs.rclone
            pkgs.glibc
            pkgs.getent
            pkgs.coreutils-full
          ];
          script = ''
            PASSWORD=$(cat ${config.sops.secrets."hestia/password".path})
            SALT=$(cat ${config.sops.secrets."hestia/salt".path})

            env RCLONE_CRYPT_PASSWORD=$PASSWORD RCLONE_CRYPT_PASSWORD2=$SALT \
            rclone ${
              lib.concatStringsSep " " [
                "mount"
                "--config=${config.environment.etc."rclone/rclone-hestia.conf".source}"
                "--log-level=INFO"
                "--umask=0"
                "--allow-other"
                "--uid=$(id -u jellyfin)"
                ''--gid=$(getent group media | cut -d":" -f3)''

                "--cache-dir=/var/cache/rclone/hestia"
                "--vfs-cache-mode=full"
                "--vfs-cache-max-size=20G"
                "--vfs-cache-max-age=72h"

                "hestia-crypt:"
                mountPath
              ]
            }
          '';
          preStop = "fusermount3 -uz ${mountPath}";
          unitConfig = {
            After = "network-online.target";
            StartLimitIntervalSec = 60;
          };
          serviceConfig = {
            Type = "simple";
            Restart = "on-abort";
            RestartSec = 5;
            StartLimitBurst = 3;
          };
          wantedBy = [ "multi-user.target" ];
        };

      programs.fuse.userAllowOther = true;

      system.fsPackages = [ pkgs.mergerfs ];

      fileSystems."/mnt/rclone/media" = {
        device = "/mnt/rclone/hestia:/mnt/data/rclone/local";
        fsType = "fuse.mergerfs";
        options = [
          "rw"
          "use_ino"
          "allow_other"
          "func.getattr=newest"
          "category.action=all"
          "category.create=ff"
          "cache.files=auto-full"
          "cache.writeback=true"
          "splice_move"
          "splice_read"
          "splice_write"
          "dropcacheonclose=true"
          "nonempty"
          "nofail"
        ];
      };

      # rclone move script
      systemd.services.rclonemove =
        let
          rcloneFilters = pkgs.writeText "rclone-filters.txt" ''
            *.png
            *.jpg
            *.nfo
            *.jpeg
            *.vtt
            *.ass
            *.vtt
            *.mp3
            *.srt
            *.svg
            *.bif
            *.json
            /trickplay/
            /metadata/
            *.metathumb
            *.db
            *.sub
            *.part
            *.nfo-orig
            localtest
          '';
        in
        {
          description = "Moves non-media files from hestia";
          path = [
            pkgs.bash
            pkgs.rclone
            pkgs.curl
          ];
          serviceConfig = {
            Type = "simple";
            User = "jellyfin";
            Group = "media";
            UMask = "0002";
          };
          script = ''
            echo "Will start Rclone Moving now."

            PASSWORD=$(cat ${config.sops.secrets."hestia/password".path})
            SALT=$(cat ${config.sops.secrets."hestia/salt".path})

            env RCLONE_CRYPT_PASSWORD=$PASSWORD RCLONE_CRYPT_PASSWORD2=$SALT \
            rclone ${
              lib.concatStringsSep " " [
                "move"

                # src
                "/mnt/rclone/hestia"

                # dst
                "/mnt/data/rclone/local"

                "--config ${config.environment.etc."rclone/rclone-hestia.conf".source}"
                "--log-level INFO"
                "--include-from ${rcloneFilters}"
                "--fast-list"
                "--stats-one-line"

                # progress
                "-P"
              ]
            }
            echo "Done Rclone Moving"
          '';
        };

      systemd.timers.rclonemove = {
        enable = true;
        wantedBy = [ "timers.target" ];
        partOf = [ "rclonemove.service" ];
        timerConfig = {
          # run every hour at minute 0
          OnCalendar = "*-*-* *:00:00";
          Unit = "rclonemove.service";
        };
      };
    };
}
