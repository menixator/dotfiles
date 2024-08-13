{
  pkgs,
  self,
  config,
  ...
}:
{
  sops.secrets."jellyfin/backup_script_api_key" = {
    format = "yaml";
    sopsFile = "${self}/secrets/jellyfin.yaml";
  };

  systemd.services.jellyseerr-backup = {
    serviceConfig.Type = "simple";
    path = with pkgs; [
      bash
      gzip
      jq
      curl
      gnutar
    ];
    script = ''
      trap 'echo "Error occurred on line $LINENO: $BASH_COMMAND (exit code: $?)" && exit 1' ERR
      TIME=$(date +"%Y-%m-%dT%H:%M:%S%z")
      DEST="/mnt/rclone/hestia/backups/jellyseerr"
      FILENAME="jellyseerr-backup-$TIME.tgz"
      SRC="/var/lib/private/jellyseerr"

      mkdir -p $DEST

      echot(){
        echo $(date +"%Y-%m-%d %T") $@
      }

      stop_service() {
          service_name="$1"
          echot "Stopping $service_name Service"
          systemctl stop "$service_name"
          if [ $? -ne 0 ]; then
              echot "Failed to stop $service_name service. Backup EXITED."
              exit
          else
              echot "Successfully stopped $service_name service"
          fi
      }

      start_service() {
          service_name="$1"
          echot "Starting $service_name Service"
          systemctl start "$service_name"
          if [ $? -ne 0 ]; then
              echot "Failed to start $service_name service. Please start it manually"
              systemctl start jellyseerr
              exit
          else
              echot "Successfully started $service_name service"
          fi
      }

      stop_service "jellyseerr"

      # Compress jellyseerr config
      echot "Compressing jellyseerr to tar"
      tar czf "$DEST/$FILENAME" "$SRC"
      if [ $? -ne 0 ]; then
          echot "Failed to compress jellyseerr to tar"
          start_service "jellyseerr"
          exit
      else
          echot "Successfully compressed jellyseerr to tar"
      fi

      start_service "jellyseerr"

    '';
  };

  systemd.timers.jellyseerr-backup = {
    enable = true;
    wantedBy = [ "timers.target" ];
    partOf = [ "jellyseerr-backup.service" ];
    timerConfig = {
      OnCalendar = "*-*-* 04:30:00";
      Unit = "jellyseerr-backup.service";
    };
  };

  systemd.services.jellyfin-backup = {
    serviceConfig.Type = "simple";
    path = with pkgs; [
      bash
      gzip
      jq
      curl
      gnutar
    ];
    script =
      let
        apiKeyPath = config.sops.secrets."jellyfin/backup_script_api_key".path;
      in
      # bash
      ''
        trap 'echo "Error occurred on line $LINENO: $BASH_COMMAND (exit code: $?)" && exit 1' ERR
        TIME=$(date +"%Y-%m-%dT%H:%M:%S%z")
        FILENAME="jellyfin-backup-$TIME.tgz"
        CONFIGDIR="/var/lib/jellyfin"
        DEST="/mnt/rclone/hestia/backups/jellyfin"
        JELLYFIN_ENDPOINT="http://127.0.0.1:8096"
        API_KEY_PATH="${apiKeyPath}"

        mkdir -p $DEST

        API_KEY=$(cat $API_KEY_PATH)
        # active SESSION_COUNT count and usernames
        SESSION_COUNT=$(curl -s "$JELLYFIN_ENDPOINT/Sessions?activeWithinSeconds=960&apikey=$API_KEY" | jq '.[] | select(.Client!="Overseerr") | .UserName' | grep -v "null" | wc -l)
        USERNAMES=$(curl -s "$JELLYFIN_ENDPOINT/Sessions?activeWithinSeconds=960&apikey=$API_KEY" | jq '.[] | select(.Client!="Overseerr") | .UserName' | grep -v "null")
        echo

        # last active SESSION_COUNT time
        ACTIVE_SESSIONS=("$(curl -s "$JELLYFIN_ENDPOINT/Sessions?activeWithinSeconds=960&apikey=$API_KEY" | jq '.[] | .LastPlaybackCheckIn' | sed 's|.*T\(.*\)|\1|' | sed -r 's/(.*\.).*/\1/' | sed -e 's/\.//' | sed -r 's/(.*:).*/\1/' | sed -e 's/..$//')")
        NOW_UTC=$(date -u +"%T" | sed -e 's/....$//')
        LAST_ACTIVE=$(echo "$ACTIVE_SESSIONS" | { read a _; echo "$a"; })
        UTC=$(echo "$NOW_UTC" | { read a _; echo "$a"; })

        echot(){
          echo $(date +"%Y-%m-%d %T") $@
        }

        stop_service() {
            service_name="$1"
            echot "Stopping $service_name Service"
            systemctl stop "$service_name"
            if [ $? -ne 0 ]; then
                echot "Failed to stop $service_name service. Backup EXITED."
                exit
            else
                echot "Successfully stopped $service_name service"
            fi
        }

        start_service() {
            service_name="$1"
            echot "Starting $service_name Service"
            systemctl start "$service_name"
            if [ $? -ne 0 ]; then
                echot "Failed to start $service_name service. Please start it manually"
                systemctl start jellyfin
                exit
            else
                echot "Successfully started $service_name service"
            fi
        }


        # Stop jellyfin if there are connected users and they are inactive
        echot "Attempting to stop jellyfin service"
        if [[ "$SESSION_COUNT" -gt 0 && "$LAST_ACTIVE" == "$UTC" ]]; then
            echot "Users: $USERNAMES are connected"
            echot "FAILURE: Jellyfin Backup EXITED"
            exit
        else
            echot "Users: $USERNAMES are connected but inactive"
            stop_service "jellyfin"
        fi

        # Compress Jellyfin folder
        echot "Compressing jellyfin to tar"
        tar czf "$DEST/$FILENAME" --exclude='*/trickplay' --exclude="*/data/introskipper" "$CONFIGDIR"
        if [ $? -ne 0 ]; then
            echot "Failed to compress jellyfin to tar"
            start_service "jellyfin"
            exit
        else
            echot "Successfully compressed jellyfin to tar"
        fi

        start_service "jellyfin"


      '';
  };

  systemd.timers.jellyfin-backup = {
    enable = true;
    wantedBy = [ "timers.target" ];
    partOf = [ "jellyfin-backup.service" ];
    timerConfig = {
      OnCalendar = "*-*-* 04:30:00";
      Unit = "jellyfin-backup.service";
    };
  };

  systemd.services.jellyfin-backup-housekeeping = {
    script = ''
      # Housekeeping
      echo "Cleaning up (Removing 5-day-old backup files)"
      find "/mnt/rclone/hestia/backups/" -type f -mtime +5 -exec rm -f {} +
    '';
  };

  systemd.timers.jellyfin-backup-housekeeping = {
    enable = true;
    wantedBy = [ "timers.target" ];
    partOf = [ "jellyfin-backup-housekeeping.service" ];
    timerConfig = {
      OnCalendar = "*-*-* 06:00:00";
      Unit = "jellyfin-backup-housekeeping.service";
    };
  };
}
