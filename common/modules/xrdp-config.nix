{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  transformXrdpConfig =
    options:
    let
      baseOptions = {
        Channels = with options.channels; {
          cliprdr = clipboardRedirection;
          rdpsnd = soundRedirection;
          rail = rail;
          drdynvc = additionalDynamicVirtualChannels;
        };

        Logging = with options.logging; {
          LogFile = logFile;
          LogLevel = logLevel;
          EnableSyslog = enableSyslog;
          SyslogLevel = syslogLevel;
          EnableConsole = enableConsole;
          ConsoleLevel = consoleLevel;
          EnableProcessId = enableProcessId;
        };

        Globals = with options.globals; {
          autorun = autorun;
          bitmap_cache = bitmapCache;
          new_cursors = newCursors;
          allow_channels = allowChannels;
          allow_multimon = allowMultipleMonitors;
          bulk_compression = bulkCompression;
          bitmap_compression = bitmapCompression;
          certificate = certificate;
          rsakeys_ini = rsaKeysIniPath;
          keymaps_path = keymapsPath;

          key_file = keyFile;
          channel_code = channelCode;
          crypt_level = cryptLevel;
          fork = fork;
          hide_log_window = hideLogWindow;
          max_bpp = maxBitsPerPixel;
          maperrortxt = pamErrorText;
          port = port;
          domain_user_separator = domainUserSeparator;
          enable_token_login = enableTokenLogin;
          security_layer = securityLayer;
          ssl_protocols = sslProtocols;
          use_vsock = useVsock;
          tcp_keepalive = tcpKeepAlive;
          tcp_no_delay = tcpNoDelay;
          tcp_send_buffer_bytes = tcpSendBufferBytes;
          tcp_recv_buffer_bytes = tcpRecvBufferBytes;
          tls_ciphers = tlsCiphers;
          use_fastpath = useFastPath;
          black = black;
          grey = grey;
          dark_grey = darkGrey;
          blue = blue;
          darkBlue = darkBlue;
          white = white;
          red = red;
          green = green;
          background = background;
        };
      };
      connections = mapAttrs (
        name: connection: with connection; {
          name = name;
          username = username;
          password = password;
          ip = ip;
          port = port;
          xserverbpp = xserverBitsPerPixel;
          disabled_encoding_mask = disabledEncodingMask;
          code = code;
          lib = connection.lib;
          chansrvport = channelServerPort;
        }
      ) options.connections;

      xrdpConfig = lib.attrsets.filterAttrsRecursive (_: v: v != null && v != { }) (
        baseOptions // connections
      );
    in
    xrdpConfig;

  transformSessionManagerConfig =
    options:
    let
      baseOptions = {
        Globals = with options.globals; {
          ListenAddress = listenAddress;
          ListenPort = listenPort;
          EnableUserWindowManager = enableUserWindowManager;
          UserWindowManager = userWindowManager;
          DefaultWindowManager = defaultWindowManager;
          ReconnectScript = reconnectScript;
        };

        Logging = with options.logging; {
          LogFile = logFile;
          LogLevel = logLevel;
          EnableSyslog = enableSyslog;
          SyslogLevel = syslogLevel;
          EnableConsole = enableConsole;
          ConsoleLevel = consoleLevel;
          EnableProcessId = enableProcessId;
        };

        ChansrvLogging = with options.channelServer.logging; {
          LogFile = logFile;
          LogLevel = logLevel;
          EnableSyslog = enableSyslog;
          SyslogLevel = syslogLevel;
          EnableConsole = enableConsole;
          ConsoleLevel = consoleLevel;
          EnableProcessId = enableProcessId;
        };

        Sessions = with options.sessions; {
          X11DisplayOffset = x11DisplayOffset;
          MaxSessions = maxSessions;
          KillDisconnected = killDisconnected;
          DisconnectedTimeLimit = disconnectedTimeLimit;
          IdleTimeLimit = idleTimeLimit;
          Policy = policy;
        };

        Security = with options.security; {
          AllowRootLogin = allowRootLogin;
          MaxLoginRetry = maxLoginRetry;
          TerminalServerUsers = terminalServerUsers;
          TerminalServerAdmins = terminalServerAdmins;
          RestrictOutboundClipboard = restrictOutboundClipboard;
          RestrictInboundClipboard = restrictInboundClipboard;
          AlwaysGroupCheck = alwaysGroupCheck;
        };
        Chansrv = with options.channelServer; {
          FuseMountName = fuseMountName;
          FileUMask = filePermissions;
          EnableFuseMount = enableFuseMount;
          UseNautilus3FlistFormat = useNautilus3FlistFormat;
        };

        SessionVariables = options.environment;
        Xorg = {
          params = options.xorg;
        };
        X11rdp = {
          params = options.x11rdp;
        };
        Xvnc = {
          params = options.xvnc;
        };
      };
    in
    lib.attrsets.filterAttrsRecursive (_: v: v != null && v != { }) baseOptions;

  logging =
    let
      loggingType = types.submodule {
        options = {
          logFile = mkOption {
            type = types.nullOr types.str;
            default = null;
          };

          logLevel = mkOption {
            type = types.nullOr (
              types.enum [
                "core"
                "error"
                "warn"
                "info"
                "debug"
              ]
            );
            default = null;
          };

          enableSyslog = mkOption {
            type = types.nullOr types.bool;
            default = null;
          };

          syslogLevel = mkOption {
            type = types.nullOr (
              types.enum [
                "core"
                "error"
                "warn"
                "info"
                "debug"
              ]
            );
            default = null;
          };

          enableConsole = mkOption {
            type = types.nullOr types.bool;
            default = null;
          };

          consoleLevel = mkOption {
            type = types.nullOr (
              types.enum [
                "core"
                "error"
                "warn"
                "info"
                "debug"
              ]
            );
            default = null;
          };

          enableProcessId = mkOption {
            type = types.nullOr types.bool;
            default = null;
          };
        };
      };
    in
    mkOption {
      type = loggingType;
      default = { };
    };

  xrdpConfigType =
    let
      connections =
        let
          connectionsType = types.submodule (
            {
              name,
              config,
              options,
              ...
            }:
            {
              options = {
                name = mkOption {
                  type = types.nullOr types.str;
                  default = null;
                };

                lib = mkOption {
                  type = types.nullOr types.str;
                  default = null;
                };

                username = mkOption {
                  type = types.nullOr types.str;
                  default = null;
                };

                password = mkOption {
                  type = types.nullOr types.str;
                  default = null;
                };

                ip = mkOption {
                  type = types.nullOr types.str;
                  default = null;
                };

                # TODO: can be -1
                port = mkOption {
                  type = types.nullOr types.number;
                  default = null;
                };

                xserverBitsPerPixel = mkOption {
                  type = types.nullOr types.number;
                  default = null;
                };

                disabledEncodingMask = mkOption {
                  type = types.nullOr types.number;
                  default = null;
                };

                code = mkOption {
                  type = types.nullOr types.number;
                  default = null;
                };

                # DISPLAY(n) | path/to/domain-socket
                channelServerPort = mkOption {
                  type = types.nullOr types.number;
                  default = null;
                };
              };
            }
          );
        in
        mkOption {
          type = types.attrsOf connectionsType;
          default = { };
        };

      channels =
        let
          channelsType = types.submodule {
            options = {
              #cliprdr
              clipboardRedirection = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              #rdpsnd
              soundRedirection = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              rail = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              #drdynvc
              additionalDynamicVirtualChannels = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              #xrdpvr
              xrdpVideoStreaming = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };
            };
          };
        in
        mkOption {
          type = channelsType;
          default = { };
        };

      globals =
        let
          globalsType = types.submodule {
            options = {
              autorun = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              allowChannels = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              allowMultipleMonitors = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              bitmapCache = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              newCursors = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              bitmapCompression = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              bulkCompression = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              rsaKeysIniPath = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              keymapsPath = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              certificate = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              keyFile = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              channelCode = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              cryptLevel = mkOption {
                type = types.nullOr (
                  types.enum [
                    "low"
                    "medium"
                    "high"
                    "fips"
                  ]
                );
                default = null;
              };

              fork = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              hideLogWindow = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              #map_bpp
              maxBitsPerPixel = mkOption {
                type = types.nullOr (
                  types.enum [
                    8
                    15
                    16
                    24
                    32
                  ]
                );
                default = null;
              };

              #pamerrortxt
              # Max length: 256
              pamErrorText = mkOption {
                type = types.nullOr (types.string);
                default = null;
              };

              port = mkOption {
                type = types.nullOr (types.port);
                default = null;
              };

              domainUserSeparator = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              enableTokenLogin = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              securityLayer = mkOption {
                type = types.nullOr (
                  types.enum [
                    "tls"
                    "rdp"
                    "negotiate"
                  ]
                );
                default = null;
              };

              sslProtocols = mkOption {
                type = types.nullOr (
                  types.listOf (
                    types.enum [
                      "SSLv3"
                      "TLSv1"
                      "TLSv1.1"
                      "TLSv1.2"
                      "TLSv1.3"
                    ]
                  )
                );
                default = null;
                apply = v: if v != null then lib.strings.concatStringsSep "," (lib.lists.unique v) else v;
              };

              useVsock = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              tcpKeepAlive = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              tcpNoDelay = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              tcpSendBufferBytes = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              tcpRecvBufferBytes = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              # Openssl compatible
              tlsCiphers = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              useFastPath = mkOption {
                type = types.nullOr (
                  types.enum [
                    "input"
                    "output"
                    "both"
                    "none"
                  ]
                );
                default = null;
              };

              black = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              grey = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              darkGrey = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              blue = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              darkBlue = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              white = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              red = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              green = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              background = mkOption {
                type = types.nullOr types.str;
                default = null;
              };
            };
          };
        in
        mkOption {
          type = globalsType;

          default = { };
        };

      xrdpConfigSubmodule = types.submodule {
        options = {
          inherit globals;
          inherit logging;
          inherit channels;
          inherit connections;
        };
      };
    in
    mkOption {
      type = xrdpConfigSubmodule;
      default = { };
    };

  sessionManagerConfigType =
    let
      globals =
        let
          globalsType = types.submodule {
            options = {
              listenAddress = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              listenPort = mkOption {
                type = types.nullOr types.port;
                default = null;
              };

              enableUserWindowManager = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              userWindowManager = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              defaultWindowManager = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              reconnectScript = mkOption {
                type = types.nullOr types.str;
                default = null;
              };
            };
          };
        in
        mkOption {
          type = globalsType;
          default = { };
        };

      sessions =
        let
          sessionsType = types.submodule {
            options = {
              x11DisplayOffset = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              maxSessions = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              killDisconnected = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              disconnectedTimeLimit = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              idleTimeLimit = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              policy = mkOption {
                type = types.nullOr (
                  types.enum [
                    "Default"
                    "UBD"
                    "UBI"
                    "UBC"
                    "UBDI"
                    "UBDC"
                  ]
                );
                default = null;
              };
            };
          };
        in
        mkOption {
          type = sessionsType;
          default = { };
        };

      security =
        let
          securityType = types.submodule {
            options = {
              allowRootLogin = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              # 0 = unlimited
              maxLoginRetry = mkOption {
                type = types.nullOr types.number;
                default = null;
              };

              terminalServerUsers = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              # ignored
              terminalServerAdmins = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              restrictOutboundClipboard = mkOption {
                type = types.nullOr (
                  types.enum [
                    "none"
                    "all"
                    "text"
                    "file"
                    "image"
                  ]
                );
                default = null;
              };

              restrictInboundClipboard = mkOption {
                type = types.nullOr (
                  types.enum [
                    "none"
                    "all"
                    "text"
                    "file"
                    "image"
                  ]
                );
                default = null;
              };

              alwaysGroupCheck = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };
            };
          };
        in
        mkOption {
          type = securityType;
          default = { };
        };

      channelServer =
        let
          channelServerType = types.submodule {
            options = {
              fuseMountName = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              # FileUMask
              filePermissions = mkOption {
                type = types.nullOr types.str;
                default = null;
              };

              enableFuseMount = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              useNautilus3FlistFormat = mkOption {
                type = types.nullOr types.bool;
                default = null;
              };

              inherit logging;
            };
          };
        in
        mkOption {
          type = channelServerType;
          default = { };
        };

      sessionManagerConfigSubmodule = types.submodule {
        options = {
          inherit logging;
          inherit globals;
          inherit sessions;
          inherit security;
          inherit channelServer;

          environment = mkOption {
            default = { };
            type =
              with lib.types;
              attrsOf (
                nullOr (oneOf [
                  str
                  path
                  package
                ])
              );
            example = {
              PATH = "/foo/bar/bin";
              LANG = "nl_NL.UTF-8";
            };
            description = lib.mdDoc "Environment variables passed to the session.";
          };

          xorg = mkOption {
            default = null;
            type = with lib.types; nullOr (listOf str);
          };

          x11rdp = mkOption {
            default = null;
            type = with lib.types; nullOr (listOf str);
          };

          xvnc = mkOption {
            default = null;
            type = with lib.types; nullOr (listOf str);
          };
        };
      };
    in
    mkOption {
      type = sessionManagerConfigSubmodule;
      default = { };
    };
in
{
  config =
    let
      configType = types.submodule {
        options = {
          xrdp = xrdpConfigType;
          sessionManager = sessionManagerConfigType;
        };
      };
    in
    mkOption {
      type = configType;
      default = { };
    };

  inherit transformXrdpConfig;
  inherit transformSessionManagerConfig;
}
