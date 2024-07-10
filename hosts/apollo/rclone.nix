{ pkgs, config, lib, ... }: {

  # TODO: Fix restart on rclone mounting services

  # enable rclone
  environment.systemPackages = with pkgs; [ mergerfs rclone ];

  # Rclone mount
  /* systemd.services.rclone-gdrive = {
       enable = true;
       description = "Rclone Mount Service";
       path = [ pkgs.fuse3 pkgs.rclone pkgs.glibc ];

       script = ''
         rclone ${
           lib.concatStringsSep " " [
             "mount"
             "--config=/etc/rclone/rclone.conf"
             "--log-level=INFO"
             "--umask=0"
             "--allow-other"
             "--timeout=1h"
             "--poll-interval=15s"
             "--dir-cache-time=1000h"
             "--cache-dir=/var/cache/rclone/gdrive"
             "--vfs-cache-mode=full"
             "--vfs-cache-max-size=15G"
             "--vfs-cache-max-age=6h"
             "crypt-gdrive:"
             "/mnt/rclone/gdrive"
           ]
         }
       '';
       preStop = "fusermount3 -uz /mnt/rclone/gdrive";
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
  */

  #systemd.services.rclone-dropbox =
  #  let concurrentOperations = builtins.toString 34;
  #  in {
  #    enable = true;
  #    description = "Rclone Mount Service";
  #    path = [ pkgs.fuse3 pkgs.rclone pkgs.glibc ];
  #    script = ''
  #      rclone ${
  #        lib.concatStringsSep " " [
  #          "mount"
  #          "--config=/etc/rclone/rclone.conf"
  #          "--log-level=INFO"
  #          "--umask=0"
  #          "--allow-other"
  #          "--timeout=1h"
  #          "--poll-interval=15s"
  #          "--dir-cache-time=1000h"
  #          "--cache-dir=/var/cache/rclone/dropbox"
  #          "--vfs-cache-mode=full"
  #          "--vfs-cache-max-size=200G"
  #          "--vfs-cache-max-age=72h"
  #          "--transfers ${concurrentOperations}"
  #          "--checkers ${concurrentOperations}"
  #          "--dropbox-batch-mode sync"

  #          "crypt-box:"
  #          "/mnt/rclone/dropbox"
  #        ]
  #      }
  #    '';
  #    preStop = "fusermount3 -uz /mnt/rclone/dropbox";
  #    unitConfig = {
  #      After = "network-online.target";
  #      StartLimitIntervalSec = 60;
  #    };
  #    serviceConfig = {
  #      Type = "simple";
  #      Restart = "on-abort";
  #      RestartSec = 5;
  #      StartLimitBurst = 3;
  #    };
  #    wantedBy = [ "multi-user.target" ];
  #  };

  environment.etc."rclone/rclone-new.conf" =
    let
      configFile = pkgs.writeText "rclone-config.conf"
        /*ini*/
        ''
          [pandora]
          type = sftp
          host = storage.example.org
          user = storage-user
          port = 23
          key_file = /run/secrets/apollo_storage/privkey
          #pubkey_file = /run/secrets/apollo_storage/pubkey

          [pandora-crypt]
          type = crypt
          remote = pandora:data
          password = REDACTED
          password2 = REDACTED
        '';
    in
    { source = configFile; };

  systemd.services.rclone-pandora =
    let
      checkers = builtins.toString 6;
      transfers = builtins.toString 3;
    in
    {
      enable = true;
      description = "Rclone Mount Service";
      path = [ pkgs.fuse3 pkgs.rclone pkgs.glibc pkgs.getent pkgs.coreutils-full ];
      script = ''
        rclone ${
          lib.concatStringsSep " " [
            "mount"
            "--config=${config.environment.etc."rclone/rclone-new.conf".source}"
            "--log-level=INFO"
            "--umask=0"
            "--allow-other"
            "--checkers ${checkers}"
            "--transfers ${transfers}"
            "--sftp-md5sum-command md5sum"
            "--sftp-sha1sum-command sha1sum"
            ''--uid=$(id -u jellyfin)''
            ''--gid=$(getent group media | cut -d":" -f3)''

            # default is 5m0s
            # "--dir-cache-time=1000h"
            "--cache-dir=/var/cache/rclone/pandora"
            "--vfs-cache-mode=full"
            "--vfs-cache-max-size=200G"
            "--vfs-cache-max-age=72h"
            "pandora-crypt:"
            "/mnt/rclone/pandora"

          ]
        }
      '';
      preStop = "fusermount3 -uz /mnt/rclone/pandora";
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

  # merge rclone gdrive and dropbox
  # TODO: Remove gdrive when migrated
  fileSystems."/mnt/rclone/media" = {
    device = "/mnt/data/rclone/local:/mnt/rclone/pandora";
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
        trickplay/**
        /metadata/
        *.metathumb
        *.db
        *.sub
        *.part
        *.nfo-orig
        localtest 
      '';

      concurrentOperations = builtins.toString 1;

    in
    {
      serviceConfig.Type = "simple";
      path = [ pkgs.bash pkgs.rclone pkgs.curl ];
      script = ''
        echo "Will start Rclone Moving now."
        rclone ${
          lib.concatStringsSep " " [
            "move"
            # src
            "/mnt/data/rclone/local"
            # dst
            "/mnt/rclone/pandora"
            "--config ${config.environment.etc."rclone/rclone-new.conf".source}"
            "--log-level INFO"
            "--exclude-from ${rcloneFilters}"
            "--delete-empty-src-dirs"
            "--fast-list"
            "--stats-one-line"

            "--sftp-md5sum-command md5sum"
            "--sftp-sha1sum-command sha1sum"

            "-P"
            # these three options were added to get around request limits
            # hitting because rclone keeps trying and failing to copy a file
            # with a really long name
            "--transfers ${concurrentOperations}"
            "--checkers ${concurrentOperations}"

            # TODO: dynamic limits based on time/number of active users
            # we want a hard limit on uploads
            # upload limit:download
            # this is in BYTES not bits
            "--bwlimit 50M:0"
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

}
