{
  flake.modules.nixos.threadfin =
    {
      pkgs,
      lib,
      config,
      self,
      ...
    }:

    let

      inherit (lib)
        mkOption
        types
        mkEnableOption
        mkPackageOption
        mkIf
        optionalAttrs
        ;
      escapeNuShellString =
        str:
        let
          forwardSlash = "\\";
          escaped =
            lib.replaceStrings
              [
                "${forwardSlash}"
                "\""
                "/"
                "\n"
                "\r"
                "\t"
              ]
              (map (c: "${forwardSlash}${c}") [
                "${forwardSlash}"
                "\""
                "/"
                "n"
                "r"
                "t"

              ])
              (toString str);
        in
        ''"${escaped}"'';
      format = pkgs.formats.json { };
      configFile = format.generate "settings.json" cfg.settings;
      cfg = config.services.threadfin;
    in
    {

      options.services.threadfin = {
        enable = mkEnableOption "M3U Proxy for Plex DVR and Emby/Jellyfin Live TV";

        packages.ffmpeg = mkPackageOption pkgs "ffmpeg-full" { };
        packages.vlc = mkPackageOption pkgs "vlc" { };
        packages.threadfin = mkOption {
          type = types.package;
          default = pkgs.callPackage "${self}/pkgs/threadfin.nix" { };
        };

        paths.backup = mkOption {
          type = types.path;
          description = ''
            Where to store the backups
          '';
          apply = lib.strings.removeSuffix "/";
        };

        paths.config = mkOption {
          type = types.path;
          description = ''
            Where to store the configurations etc
          '';
          default = "/var/lib/threadfin";
          apply = lib.strings.removeSuffix "/";
        };

        user = mkOption {
          type = types.str;
          default = "threadfin";
          description = "User account under which threadfin runs.";
        };

        group = mkOption {
          type = types.str;
          default = "threadfin";
          description = "Group account under which threadfin runs.";
        };

        settings = mkOption {
          description = ''
            Settings for threadfin
          '';

          type = lib.types.submodule {
            freeformType = format.type;
            options.port = mkOption {
              type = types.port;
              default = 34400;
              apply = builtins.toString;
            };

            options.bindIpAddress = mkOption {
              type = types.str;
              default = "127.0.0.1";
            };

            options."ffmpeg.path" = mkOption {
              type = types.str;
              readOnly = true;
              default = lib.getExe cfg.packages.ffmpeg;
            };

            options."backup.path" = mkOption {
              type = types.str;
              readOnly = true;
              default = cfg.paths.backup;
            };
            options."vlc.path" = mkOption {
              type = types.str;
              readOnly = true;
              default = lib.getExe cfg.packages.vlc;
            };
            options.version = mkOption {
              type = types.str;
              readOnly = true;
              default = "0.5.0";
            };
          };

          default = { };
        };
      };

      config = mkIf cfg.enable {
        systemd.tmpfiles.rules =
          let
            mkTmpfileRule = _path: "d '${cfg.paths.config}' 0700 ${cfg.user} ${cfg.group} - -";
          in
          # create the config path if the path isnt the state directory
          lib.lists.optional (cfg.paths.config != "/var/lib/threadfin") (mkTmpfileRule cfg.paths.config);

        systemd.services.threadfin = {
          description = "threadfin m3u proxy";
          wantedBy = [ "multi-user.target" ];
          preStart =

            let
              destination = "${cfg.paths.config}/settings.json";
              merge =
                pkgs.writeText "merge-threadfin-config.nu"
                  #nu
                  ''
                    let source = ${escapeNuShellString configFile}
                    let destination = ${escapeNuShellString destination}
                    if ( $destination | path exists ) {
                     # select the files property from the settings.json file, and
                    # if the files property exists, retain it while resetting all
                    # the other properties to the nix defined settings
                      open $destination | select files? | do { if  $in.files == null  { return {} } else $in } | merge (open $source | reject files? ) | save --force $destination;
                    } else {
                      cp $source $destination
                    }
                    chmod 644 $destination
                  '';
            in
            #bash
            ''
              ${lib.getExe pkgs.nushell} ${merge}
            '';
          serviceConfig = {
            Type = "simple";
            User = cfg.user;
            Group = cfg.group;
            ExecStart = "${cfg.packages.threadfin}/bin/threadfin -config=${cfg.paths.config}";
            Restart = "on-failure";
            ProtectSystem = "true";
            # /var/lib/$stateDirectory
            # gets automatically created
            StateDirectory = "threadfin";
            PrivateTmp = true;
          };
          restartIfChanged = true;
        };

        users.users = optionalAttrs (cfg.user == "threadfin") {
          threadfin = {
            isSystemUser = true;
            inherit (cfg) group;
          };
        };

        users.groups = optionalAttrs (cfg.group == "threadfin") { threadfin = { }; };
      };
    };
}
