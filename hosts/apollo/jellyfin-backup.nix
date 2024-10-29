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
      gzip
      gnutar
      nushell
    ];
    script =
      let
        jellyseerr-backup-script =
          pkgs.writeText "jellyseerr-backup-script"
            # nu
            ''
              use std log
              $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"

              let time = date now | format date "%Y-%m-%dT%H:%M:%S%z"
              let filename = $"jellyseerr-backup-($time).tgz"
              let config_dir = "/var/lib/private/jellyseerr"
              let dest = "/mnt/cosmos/backups/jellyseerr"

              mkdir $dest

              def stop_service [service_name:string] {
                 log info $"Stopping ($service_name) Service"   
                 systemctl stop $service_name
                 
                 if ($env.LAST_EXIT_CODE != 0) {
                   log error $"Failed to stop ($service_name) service. Backup Exitting"
                   exit
                 } else {
                   log info $"Successfully stopped ($service_name) service"
                 }
              }

              def start_service [service_name:string] {
                 log info $"Starting ($service_name) Service"   
                 systemctl start $service_name
                 
                 if ($env.LAST_EXIT_CODE != 0) {
                   log error $"Failed to start ($service_name) service. Please start it manually"
                   exit
                 } else {
                   log info $"Successfully started ($service_name) service"
                 }
              }

              stop_service "jellyseerr"

              # Compress Jellyfin folder
              log info "Compressing jellyfin to tar"

              tar czf $"($dest)/($filename)" $"($config_dir)"

              if ($env.LAST_EXIT_CODE != 0 ) {
                 log error "Failed to compress jellyfin to tar"
                 start_service "jellyseerr"
                 exit
              } else {
                 log info $"Successfully compressed jellyfin to tar"
              }

              start_service "jellyseerr"
            '';
      in
      ''
        nu ${jellyseerr-backup-script}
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
      gzip
      gnutar
      nushell
    ];
    script =
      let
        apiKeyPath = config.sops.secrets."jellyfin/backup_script_api_key".path;
        jellyfin-backup-script =
          pkgs.writeText "jellyfin-backup-script"
            # nu
            ''
              use std log
              $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"

              let time = date now | format date "%Y-%m-%dT%H:%M:%S%z"
              let filename = $"jellyfin-backup-($time).tgz"
              let config_dir = "/var/lib/jellyfin"
              let dest = "/mnt/cosmos/backups/jellyfin"
              let jellyfin_endpoint = "http://127.0.0.1:8096"
              let api_key_path = "${apiKeyPath}"

              mkdir $dest

              # TODO: Pass this from systemd
              let api_key = open $api_key_path
               
              let response = try {
                http get $"($jellyfin_endpoint)/Sessions?activeWithinSeconds=960" --headers [Authorization $'MediaBrowser Token="($api_key)"']
              } catch {
                |err| log error $"Request failed. Error: ($err.msg)"

                exit  
              }

              if ($response == null) {
                 log error "response returned was null"
                 exit
              }

              # get active session count and the usernames
              let filtered_response = $response | where Client != "Overseerr"
              let session_count = $filtered_response | length
              #let usernames = $filtered_response | get UserName

              # last active session time
              #let active_session = $filtered_response | get LastPlaybackCheckIn | each {into datetime} | sort --reverse | get 0

              let usernames = ""
              let active_session = (date now) - 11min

              if $session_count > 0 {
                let usernames = $filtered_response | get UserName
                let active_session = $filtered_response | get LastPlaybackCheckIn | each { into datetime } | sort --reverse | get 0
              }

              def stop_service [service_name:string] {
                 log info $"Stopping ($service_name) Service"   
                 systemctl stop $service_name
                 
                 if ($env.LAST_EXIT_CODE != 0) {
                   log error $"Failed to stop ($service_name) service. Backup Exitting"
                   exit
                 } else {
                   log info $"Successfully stopped ($service_name) service"
                 }
              }

              def start_service [service_name:string] {
                 log info $"Starting ($service_name) Service"   
                 systemctl start $service_name
                 
                 if ($env.LAST_EXIT_CODE != 0) {
                   log error $"Failed to start ($service_name) service. Please start it manually"
                   exit
                 } else {
                   log info $"Successfully started ($service_name) service"
                 }
              }

              # Stop jellyfin if there are no connected users
              log info "Attempting to stop jellyfin service"
              if (((date now) - $active_session) > 10min) {
                log info $"Users: ($usernames) are connected but inactive"

                stop_service "jellyfin"
              } else {
                log warning $"Users: ($usernames) are connected"
                log error "FAILURE: Jellyfin Backup EXITED"
                exit
              }

              # Compress Jellyfin folder
              log info "Compressing jellyfin to tar"

              tar czf $"($dest)/($filename)" --exclude='*/trickplay' --exclude="*/data/introskipper" $"($config_dir)"

              if ($env.LAST_EXIT_CODE != 0 ) {
                 log error "Failed to compress jellyfin to tar"
                 start_service "jellyfin"
                 exit
              } else {
                 log info $"Successfully compressed jellyfin to tar"
              }

              start_service "jellyfin"
            '';
      in
      ''
        nu ${jellyfin-backup-script}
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
