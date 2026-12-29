{
  flake.aspects.nixos.apollo.jellyfin-backup =
    {
      pkgs,
      config,
      ...
    }:
    let
      parentDir = "/mnt/cosmos/backups";
    in
    {
      systemd.services.jellyseerr-backup = {
        serviceConfig.Type = "simple";
        serviceConfig.PrivateTmp = true;
        onFailure = [ "backup-failed@%N.service" ];
        path = with pkgs; [
          gzip
          nushell
          gnutar
          util-linux
          config.services.postgresql.package
        ];
        script =
          let
            jellyseerr-backup-script = pkgs.writeText "jellyseerr-backup-script" ''
              use std/log
              $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"

              let time = date now | format date "%Y-%m-%dT%H:%M:%S%z"
              let filename = $"jellyseerr-backup-($time).tgz"
              let config_dir = "/var/lib/private/jellyseerr"
              let dest = "${parentDir}/jellyseerr"
              let archive = $"($dest)/($filename)"
              let staging = "/var/tmp/jellyseerr-backup"

              mkdir $dest $staging

              log info "Dumping jellyseerr database"
              runuser -u postgres -- pg_dump --format=custom ${config.services.jellyseerr.databaseConfig.name} o> $"($staging)/jellyseerr.pgdump"
              pg_restore --file /dev/null $"($staging)/jellyseerr.pgdump"

              log info "Compressing jellyseerr to tar"
              let result = tar czf $archive $"--exclude=($config_dir)/cache" $config_dir -C $staging jellyseerr.pgdump | complete

              if $result.exit_code > 1 {
                log error $"Failed to compress jellyseerr to tar: ($result.stderr)"
                exit 1
              }

              log info "Verifying"
              # In case housekeeping deletes the good backups after the service gets accidentally wiped
              let previous = ls $dest | where name ends-with ".tgz" | where name != $archive | sort-by modified | last 1
              if ($previous | is-not-empty) and (ls $archive).0.size < $previous.0.size * 0.8 {
                log error $"Backup is much smaller than ($previous.0.name)"
                exit 1
              }

              log info "Successfully backed up jellyseerr"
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
        serviceConfig.PrivateTmp = true;
        onFailure = [ "backup-failed@%N.service" ];
        path = with pkgs; [
          gzip
          gnutar
          nushell
          sqlite
        ];
        script =
          let
            jellyfin-backup-script = pkgs.writeText "jellyfin-backup-script" ''
              use std/log
              $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"

              let time = date now | format date "%Y-%m-%dT%H:%M:%S%z"
              let filename = $"jellyfin-backup-($time).tgz"
              let config_dir = "/var/lib/jellyfin"
              let dest = "${parentDir}/jellyfin"
              let archive = $"($dest)/($filename)"
              let staging = "/var/tmp/jellyfin-backup"

              mkdir $dest $staging

              # Snapshot copies, since jellyfin will keep writing to them
              log info "Copying databases"
              let databases = glob $"($config_dir)/**/*.{db,sqlite,sqlite3}" --no-dir | where { (head -c 15 $in) == "SQLite format 3" }
              for db in $databases {
                let copy = $"($staging)($db)"
                mkdir ($copy | path dirname)
                # .backup restarts whenever jellyfin writes mid-copy
                # https://www.sqlite.org/c3ref/backup_finish.html#sqlite3backupstep
                sqlite3 -cmd ".timeout 30000" $db $"VACUUM INTO '($copy)'"
                chown --reference $db $copy
                chmod --reference $db $copy

                let check = sqlite3 $copy "PRAGMA integrity_check" | str trim
                if $check != "ok" {
                  log error $"Integrity check failed for ($db): ($check)"
                  exit 1
                }
              }

              log info "Compressing jellyfin to tar"
              let excludes = $databases | each { |db| [$"--exclude=($db)" $"--exclude=($db)-*"] } | flatten
              let result = tar czf $archive '--exclude=*/trickplay' '--exclude=*/data/introskipper' '--exclude=*/transcodes' ...$excludes $config_dir -C $staging ...($databases | path relative-to /) | complete
              if $result.exit_code > 1 {
                log error $"Failed to compress jellyfin to tar: ($result.stderr)"
                exit 1
              }

              log info "Verifying"
              # In case housekeeping deletes the good backups after the service gets accidentally wiped
              let previous = ls $dest | where name ends-with ".tgz" | where name != $archive | sort-by modified | last 1
              if ($previous | is-not-empty) and (ls $archive).0.size < $previous.0.size * 0.8 {
                log error $"Backup is much smaller than ($previous.0.name)"
                exit 1
              }

              log info "Successfully backed up jellyfin"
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

      systemd.services."backup-failed@" = {
        serviceConfig.Type = "oneshot";
        path = [ pkgs.nushell ];
        scriptArgs = "%i";
        script =
          let
            backup-failed-script = pkgs.writeText "backup-failed-script" ''
              def main [unit: string] {
                let token = open --raw ${config.sops.secrets."jam/bot_token".path} | str trim
                let chat = open --raw ${config.sops.secrets."jam/owner".path} | from toml | get owner.telegram_id
                let logs = journalctl --unit $unit --lines 20 --output cat | ansi strip

                http post --content-type application/json $"https://api.telegram.org/bot($token)/sendMessage" {
                  chat_id: $chat
                  text: ($"($unit) failed\n($logs)" | str substring 0..3999)
                } | ignore
              }
            '';
          in
          ''
            nu ${backup-failed-script} "$1"
          '';
      };

      # Copies JAM's nightly archive out of its state folder
      systemd.services.jellyfin-account-manager-copy = {
        serviceConfig.Type = "oneshot";
        onFailure = [ "backup-failed@%N.service" ];
        path = with pkgs; [
          gzip
          coreutils
        ];
        script = ''
          set -euo pipefail
          dest=${parentDir}/jellyfin-account-manager
          mkdir -p "$dest"
          latest=$(ls -1t ${config.services.jellyfin-account-manager.backups.dir}/jam-*.tar | head -n 1)
          gzip -c "$latest" > "$dest/jellyfin-account-manager-backup-$(date +%Y-%m-%dT%H:%M:%S%z).tar.gz"
        '';
      };

      systemd.timers.jellyfin-account-manager-copy = {
        enable = true;
        wantedBy = [ "timers.target" ];
        partOf = [ "jellyfin-account-manager-copy.service" ];
        timerConfig = {
          OnCalendar = "*-*-* 04:30:00";
          Unit = "jellyfin-account-manager-copy.service";
        };
      };

      # in case copy silently keeps taking the last good archive only
      systemd.services.jellyfin-account-manager-backup.onFailure = [ "backup-failed@%N.service" ];

      systemd.services.jellyfin-backup-housekeeping = {
        script = ''
          # Housekeeping
          echo "Cleaning up (Removing 5-day-old backup files)"
          find "${parentDir}" -type f -mtime +5 -exec rm -f {} +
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
    };
}
