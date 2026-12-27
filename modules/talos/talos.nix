{
  flake.modules.nixos.talos =
    {
      config,
      pkgs,
      lib,
      bleeding,
      ...
    }:
    with lib;
    let

      mkVariantSubmodule =
        { name, defaultSuffix }:
        {
          options = {
            enable = mkOption {
              type = types.bool;
              default = false;
              description = "Enable the ${name} variant";
            };

            suffix = mkOption {
              type = types.str;
              description = "Suffix for ${name} variant set";
              default = defaultSuffix;
            };

            entries = mkOption {
              type = types.listOf types.str;
              description = "Static entries to add to the variant set";
              default = [ ];
            };
          };
        };

      variantsSubmodule = {
        options = {
          ipv4 = mkOption {
            type = types.submodule (mkVariantSubmodule {
              name = "ipv4";
              defaultSuffix = "";
            });
            default = {

            };
          };

          ipv6 = mkOption {
            type = types.submodule (mkVariantSubmodule {
              name = "ipv6";
              defaultSuffix = "_v6";
            });

            default = { };

          };

        };
      };

      mkSetSubmodule =
        { tableName }:
        { name, ... }:
        {
          options = {
            # TODO: can it be null?
            filters = mkOption { type = types.listOf types.str; };

            tableName = mkOption {
              type = types.str;
              description = "The table's name.";
              readOnly = true;
            };

            namePrefix = mkOption {
              type = types.str;
              description = "The set's name prefix";
              default = name;

              readOnly = true;

            };

            source = mkOption {
              type = types.enum [
                "dbip-asn-lite"
                "dbip-country-lite"
                "icloud-relay"
              ];
            };

            type = mkOption {
              type = types.enum [
                "ipv4_addr"
                "ipv6_addr"
              ];
            };

            variants = mkOption {
              type = types.submodule variantsSubmodule;
              default = { };
            };

            # TODO: add this as a comment
            description = mkOption {
              type = types.nullOr types.str;
              default = null;
            };
          };

          config = {
            inherit tableName;
          };

        };

      tableSubmodule =
        { name, config, ... }:
        {
          options = {
            enable = mkOption {
              type = types.bool;
              default = true;
              description = "Enable this table.";
            };

            name = mkOption {
              type = types.str;
              description = "The table's name.";
              readOnly = true;
            };

            contents = mkOption {
              type = types.lines;
              description = "The table's contents";
              default = "";
            };

            family = mkOption {
              description = "The table family";
              type = types.enum [
                "ip"
                "ip6"
                "inet"
                "arp"
                "bridge"
                "netdev"
              ];
            };

            sets = mkOption {
              type = types.attrsOf (
                types.submodule (mkSetSubmodule {
                  tableName = name;
                })
              );
              default = { };
            };

            preRules = mkOption {
              type = types.lines;
              description = "Rules to insert prior to the `table` statement";
              default = "";
            };

            postRules = mkOption {
              type = types.lines;
              description = "Rules to insert after `table` statement";
              default = "";
            };

          };

          config = {
            inherit name;
            postRules = ''
              include "/var/lib/talos/tables/${name}_${config.family}/**.nft"
            '';

          };
        };
    in
    {

      options = {
        services.talos = {

          cacheDir = lib.mkOption {
            default = "/var/cache/talos";
            type = lib.types.str;
            description = ''
              cache directory for talos
            '';
          };
          enable = mkOption {
            type = types.bool;
            default = false;
            description = ''
              whether to enable talos service
            '';
          };

          tables = mkOption {
            type = types.attrsOf (types.submodule tableSubmodule);

            default = { };

            description = ''
              Tables to be added to ruleset.
              Tables will be added together with delete statements to clean up the table before every update.
            '';

            example = {
              filter = {
                family = "inet";
                content = "";
              };
            };
          };
        };
      };

      ###### implementation

      config =

        let
          cfg = config.services.talos;

          # TODO: use maxmind
          # https://dev.maxmind.com/geoip/geolite2-free-geolocation-data
          talos = ./talos.nu;

          allsetsMetadata = lib.pipe cfg.tables [
            (lib.attrsets.mapAttrsToList (
              _tableName: table:
              (lib.attrsets.mapAttrsToList (_setName: set: (set // { inherit table; })) table.sets)
            ))
            lib.flatten
          ];
          talosGenerator =
            let
              setsAsString = map (
                set:
                let
                  filters = lib.strings.concatStringsSep " or " (map (filter: " ( ${filter} )") set.filters);
                  fetchAndWrite =
                    set: type: setName: extra:
                    #nu
                    # (talos fetch dbip-country-lite     |polars collect) | polars filter-with  ( $in.country == "MV" or $in.country == "TH" and ( $in.country | polars is-in (["US" "MY"] | polars into-df) ) )  | polars collect
                    ''
                      talos fetch ${set.source}
                      | do { polars filter-with (${filters})  }
                      | talos serialize ${set.source} ${set.table.family} ${set.table.name} ${setName} ${type}  --extra ${builtins.toJSON extra}
                      | append "\n"
                      | str join "\n"
                      | save -a $file
                    '';

                in
                # nu
                ''
                  do {

                  let file =  "/tmp/tables/${set.tableName}_${set.table.family}/${set.namePrefix}.nft";

                  if ( $file | path exists ) {
                    rm $file
                  }

                  if ( not ( $file | path dirname | path exists ) ) {
                    mkdir   ($file | path dirname)
                  }

                  ${lib.optionalString set.variants.ipv4.enable (
                    fetchAndWrite set "v4" "${set.namePrefix}${set.variants.ipv4.suffix}" set.variants.ipv4.entries
                  )}
                  ${lib.optionalString set.variants.ipv6.enable (
                    fetchAndWrite set "v6" "${set.namePrefix}${set.variants.ipv6.suffix}" set.variants.ipv6.entries
                  )}


                  cp -r ./tables /var/lib/talos/
                  }
                ''
              ) allsetsMetadata;

              finalSets = lib.strings.concatStringsSep "\n" setsAsString;

            in
            pkgs.writeText "talos-generate"
              # nu
              ''
                use ${talos} dbip *
                use ${talos} icloud-relay *
                use ${talos} *
                  


                rm -rf /var/lib/talos/tables/
                ${finalSets}
              '';

        in
        mkIf cfg.enable {
          ###### interface
          assertions =

            let
              tableDuplicates = lib.lists.flatten (
                lib.attrsets.mapAttrsToList (

                  tableName: table:
                  let
                    tableSetNames = lib.lists.flatten (
                      lib.attrsets.mapAttrsToList (
                        setName: set:
                        (
                          (lib.lists.optional set.variants.ipv4.enable {
                            source = "${tableName}.${setName}.variants.ipv4.suffix";
                            name = setName + set.variants.ipv4.suffix;
                          })
                          ++ (lib.lists.optional set.variants.ipv6.enable {
                            source = "${tableName}.${setName}.variants.ipv6.suffix";
                            name = setName + set.variants.ipv6.suffix;
                          })

                        )

                      ) table.sets
                    );

                    setsNamesGrouped = builtins.groupBy (name: name.name) tableSetNames;

                    duplicateSetNames = lib.attrsets.filterAttrs (
                      _: value: ((builtins.length value) > 1)
                    ) setsNamesGrouped;
                  in
                  {
                    # making sure that there aren't any naming clashes within the table.
                    assertion = (builtins.length (builtins.attrNames duplicateSetNames)) == 0;
                    message =
                      let
                        duplicateMessage = lib.attrsets.mapAttrsToList (setName: sources: ''
                              ${setName}:
                          ${lib.concatStringsSep "\n" (map (source: "      services.talos.tables.${source.source}") sources)}
                        '') duplicateSetNames;
                      in
                      ''
                        talos: duplicate set names found
                        ${lib.strings.concatStringsSep "\n" duplicateMessage}
                      '';

                  }
                ) cfg.tables
              );
            in
            tableDuplicates;
          boot.blacklistedKernelModules = [ "ip_tables" ];
          environment.systemPackages = [ pkgs.nftables ];

          systemd.services.talos =
            let
              enabledTables = filterAttrs (_: table: table.enable) cfg.tables;
              deletionsScript = pkgs.writeScript "talos-deletions" ''
                ${concatStringsSep "\n" (
                  mapAttrsToList (_: table: ''
                    table ${table.family} ${table.name}
                    delete table ${table.family} ${table.name}
                  '') enabledTables
                )}
              '';
              deletionsScriptVar = "/var/lib/talos/deletions.nft";
              rulesScript =

                let
                  setCreation = lib.lists.imap0 (
                    _index: set:
                    # TODO: fold this into a function or something
                    # TODO: allow different descriptions for the two sets
                    let
                      v4Set = lib.optionalString set.variants.ipv4.enable ''
                        set ${set.namePrefix + set.variants.ipv4.suffix} {
                          type ipv4_addr;
                          #flags interval, auto-merge;
                          flags interval;
                          ${lib.optionalString (set.description != null) ''comment "${set.description}";''}
                        }
                      '';
                      v6Set = lib.optionalString set.variants.ipv6.enable ''
                        set ${set.namePrefix + set.variants.ipv6.suffix} {
                          type ipv6_addr;
                          #flags interval, auto-merge;
                          flags interval;
                          ${lib.optionalString (set.description != null) ''comment "${set.description}";''}
                        }
                      '';

                    in
                    ''
                      ${v4Set}
                      ${v6Set}
                    ''

                  ) allsetsMetadata;
                  setContent = ''
                    ${bleeding.lib.trimWith {
                      start = true;
                      end = true;
                    } (lib.concatStringsSep "\n" setCreation)}
                  '';
                in
                pkgs.writeTextFile {
                  name = "talos-rules";
                  executable = true;
                  text = ''
                    # previous deletions, if any
                    include "${deletionsScriptVar}"
                    # current deletions
                    include "${deletionsScript}"
                    ${concatStringsSep "\n" (
                      mapAttrsToList (_: table: ''
                        ${table.preRules}

                        table ${table.family} ${table.name} {
                          ${setContent}
                          ${table.contents}
                        }

                        ${table.postRules}
                      '') enabledTables
                    )}
                  '';
                };
              polarsPlugin = bleeding.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nushellPlugins.polars;
            in
            {
              description = "talos gatekeeper layer for nftables";
              after = [ "sysinit.target" ];
              before = [
                "network-pre.target"
                "shutdown.target"
              ];
              conflicts = [ "shutdown.target" ];
              wants = [
                "network-pre.target"
                "sysinit.target"
              ];
              wantedBy = [ "multi-user.target" ];
              path = with pkgs; [
                nftables
                bleeding.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nushell
                curl
                gzip
                coreutils
              ];
              environment = {
                # TODO: I don't think this gets passed into talos
                TALOS_CACHE_DIR = cfg.cacheDir;
                NU_LOG_LEVEL = "DEBUG";
              };
              reloadIfChanged = true;
              script = ''
                # ensureDeletions
                nu --plugins ${polarsPlugin}/bin/nu_plugin_polars -- ${talosGenerator}
                touch ${deletionsScriptVar}
                # rulesScript
                nft -f ${rulesScript}
              '';
              postStart = ''
                cp ${deletionsScript} ${deletionsScriptVar}
              '';

              reload =
                # bash
                ''
                  nu --plugins ${polarsPlugin}/bin/nu_plugin_polars -- ${talosGenerator}
                  # ensureDeletions
                  touch ${deletionsScriptVar}
                  # rulesScript
                  nft -f ${rulesScript}
                  cp ${deletionsScript} ${deletionsScriptVar}
                '';

              preStop = ''
                nft -f ${deletionsScriptVar}
                # cleanupDeletionsScript
                rm ${deletionsScriptVar}
              '';

              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                /*
                  Sets the working directory for processes in a service.
                  Path Options: Can be a relative path or "~" for the user’s home directory.
                  Defaults:
                      No value: Defaults to root directory (system service) or user's home directory (user service).
                  Prefix "-": A missing directory isn't fatal.
                  Dependencies: May add extra dependencies. (eg: mounts for that path)

                  Gotchas:

                  Relative paths depend on RootDirectory= or RootImage=.
                  The "-" prefix prevents fatal errors but may cause unexpected issues.
                */
                # This is ephemeral
                WorkingDirectory = "/tmp";
                # ephmeral /tmp and /var/tmp thats scoped to the service
                PrivateTmp = true;

                # The cache of all the sets will go here
                # /var/cache
                CacheDirectory = "talos";
                # state directory will have the last generated sets
                # /var/lib/talos
                StateDirectory = "talos";
                # These two are the only three paths that the service can write to
                ReadWritePaths = [
                  "/var/cache/talos"
                  "/var/lib/talos"
                  "/tmp"
                ];

                # No access to non-loopback interfaces.
                # The services can still initiate connections outside
                PrivateNetwork = false;
              };
              unitConfig.DefaultDependencies = false;
            };
        };
    };
}
