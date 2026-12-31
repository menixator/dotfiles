/*
  {
    "MESSAGE": "LogRecord #28",
    "PRIORITY": "6",
    "SYSLOG_FACILITY": "3",
    "SYSLOG_IDENTIFIER": "otelcol-contrib",
    "_BOOT_ID": "f207f58d3516475b935ea87ef95d329a",
    "_CAP_EFFECTIVE": "0",
    "_CMDLINE": "/nix/store/s422ld620qbfjg3bkpprd4cx62dgkbhi-otelcol-contrib-0.124.0/bin/otelcol-contrib --config=file:/nix/store/w9clk93h8msjjv7msb3wy1fnvny9938k-config.yaml",
    "_COMM": "otelcol-contrib",
    "_EXE": "/nix/store/s422ld620qbfjg3bkpprd4cx62dgkbhi-otelcol-contrib-0.124.0/bin/otelcol-contrib",
    "_GID": "64402",
    "_HOSTNAME": "mizora",
    "_MACHINE_ID": "9ebb7b50dac44f7e8db72b176179b9cc",
    "_PID": "27164",
    "_RUNTIME_SCOPE": "system",
    "_STREAM_ID": "cd544d0595b34ead9edc38aac1ed42d4",
    "_SYSTEMD_CGROUP": "/system.slice/opentelemetry-collector.service",
    "_SYSTEMD_INVOCATION_ID": "a03b0cfc9277431eb69635409a5ed83b",
    "_SYSTEMD_SLICE": "system.slice",
    "_SYSTEMD_UNIT": "opentelemetry-collector.service",
    "_TRANSPORT": "stdout",
    "_UID": "64402",
    "__CURSOR": "s=941e93f891544861a42c1bb082557f9d;i=1d8fe3;b=f207f58d3516475b935ea87ef95d329a;m=456392294;t=641ac5bcd031a;x=544b263010e06c01",
    "__MONOTONIC_TIMESTAMP": "18626454164",
    "__SEQNUM": "1937379",
    "__SEQNUM_ID": "941e93f891544861a42c1bb082557f9d"
  }
*/
{
  flake.aspects.nixos.mizora.otel-collector =
    { pkgs, ... }:
    {

      services.opentelemetry-collector = {
        enable = true;
        package = pkgs.opentelemetry-collector-contrib;
        settings = {

          receivers = {
            journald = {
              directory = "/var/log/journal";
              matches = [
                {
                  _SYSTEMD_UNIT = "sshd.service";
                }
                {
                  SYSTEMD_UNIT = "sshd.service";
                }
              ];

              operators = [
              ];
            };
          };
          processors = {
            # https://github.com/open-telemetry/opentelemetry-collector-contrib/blob/d97fdbfc606ed2a24450261c8f4df9b585a28f23/processor/transformprocessor/README.md
            "transform/journald" = {
              error_mode = "propagate";
              log_statements =

                (map (field: ''delete_key(log.body, "${field}")'') [
                  "__SEQNUM"
                  "__SEQNUM_ID"
                  "__CURSOR"
                  "SYSLOG_TIMESTAMP"
                  "__REALTIME_TIMESTAMP"
                  "_SOURCE_REALTIME_TIMESTAMP"
                  "HELLO"
                ])
                ++ [
                  ''set(resource.attributes["host.name"], log.body["_HOSTNAME"])''
                  ''delete_key(log.body, "_HOSTNAME")''

                  ''set(resource.attributes["host.id"], log.body["_MACHINE_ID"])''
                  ''delete_key(log.body, "_MACHINE_ID")''

                  ''set(resource.attributes["host.boot_id"], log.body["_BOOT_ID"])''
                  ''delete_key(log.body, "_BOOT_ID")''

                  ''set(resource.attributes["host.uptime"], Duration(Concat([log.body["__MONOTONIC_TIMESTAMP"], "us"], "")))''
                  ''delete_key(log.body, "__MONOTONIC_TIMESTAMP")''

                  ''set(resource.attributes["process.command_line"], log.body["_EXE"])''
                  ''delete_key(log.body, "_EXE")''

                ];
            };

            "attributes/journal" = {
              actions = [

                #{
                #  action = "upsert";
                #  key = "host.boot_id";
                #  "host.boot_id" = "_BOOT_ID";
                #}
                {
                  action = "insert";
                  key = "hello";
                  value = "workld";
                }
                {
                  action = "delete";
                  key = "Body.__SEQNUM";
                }
                {
                  action = "delete";
                  key = "attributes.body.__SEQNUM_ID";
                }
                {
                  action = "delete";
                  key = "attributes.body.__CURSOR";
                }
                {
                  action = "delete";
                  key = "attributes.body.SYSLOG_TIMESTAMP";
                }
                {
                  action = "delete";
                  key = "attributes.body.__REALTIME_TIMESTAMP";
                }
                {
                  action = "delete";
                  key = "attributes.body._SOURCE_REALTIME_TIMESTAMP";
                }
              ];

            };
          };

          exporters = {
            debug = {
              verbosity = "detailed";
            };
          };

          service = {
            pipelines = {
              logs = {
                receivers = [ "journald" ];
                processors = [
                  "transform/journald"
                  "attributes/journal"
                ];
                exporters = [ "debug" ];
              };
            };
          };
        };
      };
    };
}
