{
  lib,
  config,
  self,
  ...
}:

let
  vectorEnv = config.sops.secrets."vector.env".path;
in
{

  sops.secrets."vector.env" = {
    format = "dotenv";
    sopsFile = "${self}/secrets/mizora/vector.env";
  };

  systemd.services.vector.serviceConfig.EnvironmentFile = [ vectorEnv ];
  services.vector = {
    enable = true;
    journaldAccess = true;
    validateConfig = false;
    settings = {

      sources.journald_sshd = {
        type = "journald";
        include_units = [
          "sshd"
        ];
        include_matches = {
          # UNIT=sshd.service will capture start and stop messages for the service
          UNIT = [ "sshd.service" ];
        };
        log_namespace = false;
      };

      transforms.parse_sshd = {
        type = "remap";
        inputs = [ "journald_sshd" ];
        source =
          let
            fields = {
              int = journalField: {
                type = "int";
                generate =
                  field:
                  #vrl
                  ''
                    # ${field} = ${journalField}
                    if exists(event.${journalField}) {
                      parsed_int, err = to_int(del(.${journalField}))
                      if err != null {
                        event = set!(event, ${builtins.toJSON (lib.strings.splitString "." field)}, parsed_int)
                      }
                    }
                  '';
              };

              duration_ms = journalField: {
                type = "duration";
                generate =
                  field:
                  #vrl
                  ''

                    # ${field} = ${journalField}
                    if exists(event.${journalField}) {
                      parsed_int, err = to_int(del(.${journalField}))
                      if err != null {
                        event = set!(event, ${builtins.toJSON (lib.strings.splitString "." field)}, parsed_int/1000000)
                      }
                    }
                  '';
              };

              string = journalField: {
                type = "string";
                generate =
                  field:
                  #vrl
                  ''
                    if exists(.${journalField}) {
                      event = set!(event, ${builtins.toJSON (lib.strings.splitString "." field)}, del(.${journalField}))
                    }
                  '';
              };

            };
            #  deadnix: skip
            fieldMap = {
              # stuff that vector adds
              "host.name" = "host";
              message = "message";
              "@timestamp" = "timestamp";

              # ECS (keyword): Unique identifier of the boot session
              "host.boot_id" = "_BOOT_ID";
              # ECS (keyword): Unique identifier of the host machine
              "host.id" = "_MACHINE_ID";
              # ECS (long): Host uptime in microseconds since boot
              "host.uptime" = fields.duration_ms "__MONOTONIC_TIMESTAMP";
              # ECS (keyword): Identifier for the syslog application
              "log.syslog.appname" = "SYSLOG_IDENTIFIER";
              # ECS (long): Process ID that originated the syslog message
              "log.syslog.procid" = fields.int "SYSLOG_PID";
              # ECS (long): Syslog numeric facility code
              "log.syslog.facility.code" = "SYSLOG_FACILITY";
              # ECS (long): Syslog priority of the log event
              "log.syslog.priority" = "PRIORITY";
              # ECS (keyword): Function name in source code where log originated
              "log.origin.function" = "CODE_FUNC";
              # ECS (keyword): Source code file name where log originated
              "log.origin.file.name" = "CODE_FILE";
              # ECS (long): Line number in source code where log originated
              "log.origin.file.line" = fields.int "CODE_LINE";
              # ECS (keyword[]): Process capabilities (parsed from bitmask to capability names)
              "process.capabilites" = "_CAP_EFFECTIVE";
              # ECS (keyword): Full command line with arguments
              "process.cmd" = "_CMDLINE";
              # ECS (keyword): Absolute path to the process executable
              "process.executable" = "_EXE";
              # ECS (keyword): Process name
              "process.name" = "_COMM";
              # ECS (long): Process identifier
              "process.pid" = fields.int "_PID";
              # ECS (keyword): User identifier
              "process.user.id" = fields.int "_UID";
              # ECS (keyword): Group identifier
              "process.group.id" = fields.int "_GID";
              # ECS (long): Number of write operations performed
              "process.io.write.operations" = fields.int "IO_METRIC_WRITE_OPERATIONS";
              # ECS (long): Number of read operations performed
              "process.io.read.operations" = fields.int "IO_METRIC_READ_OPERATIONS";
              # ECS (long): Bytes written
              "process.io.write.bytes" = fields.int "IO_METRIC_WRITE_BYTES";
              # ECS (long): Bytes read
              "process.io.read.bytes" = fields.int "IO_METRIC_READ_BYTES";
              # ECS (long): Exit code of the process (signal number if killed)
              "process.exit_code" = fields.int "EXIT_STATUS";

              # Non-standard ECS fields
              # systemd: Either "system" or "user", indicating the runtime scope
              "systemd.runtime_scope" = "_RUNTIME_SCOPE";
              # systemd: Control group path in the systemd hierarchy
              "systemd.cgroup" = "_SYSTEMD_CGROUP";
              # systemd: Invocation ID of the unit (128-bit ID assigned when unit starts)
              "systemd.invocation_id" = "_SYSTEMD_INVOCATION_ID";
              # systemd: Slice unit the process belongs to
              "systemd.slice" = "_SYSTEMD_SLICE";
              # systemd: Transport mechanism used to submit log entry (syslog, stdout, kernel, etc)
              "systemd.transport" = "_TRANSPORT";
              # systemd: Systemd unit name
              "systemd.unit" = "_SYSTEMD_UNIT";
              # systemd: Type of job (start, stop, restart, reload, etc)
              "systemd.job.type" = "JOB_TYPE";
              # systemd: Numeric job identifier
              "systemd.job.id" = fields.int "JOB_ID";
              # systemd: Result of job execution (done, failed, canceled, timeout, etc)
              "systemd.job.result" = "JOB_RESULT";
              # systemd: 128-bit message identifier for recognizing certain message types
              "systemd.message_id" = "MESSAGE_ID";
              # systemd: Thread identifier
              "process.threadid" = fields.int "TID";
              # systemd: Number of IP packets received
              "systemd.metrics.ip.ingress.packets" = fields.int "IP_METRIC_INGRESS_PACKETS";
              # systemd: Bytes sent over IP
              "systemd.metrics.ip.egress.bytes" = fields.int "IP_METRIC_EGRESS_BYTES";
              # systemd: Number of IP packets sent
              "systemd.metrics.ip.egress.packets" = fields.int "IP_METRIC_EGRESS_PACKETS";
              # systemd: Bytes received over IP
              "systemd.metrics.ip.ingress.bytes" = fields.int "IP_METRIC_INGRESS_BYTES";
              # systemd: Peak swap memory usage in bytes
              "systemd.metrics.memory_swap_peak" = fields.int "MEMORY_SWAP_PEAK";
              # systemd: CPU time consumed in nanoseconds
              "systemd.metrics.cpu_usage_nsec" = fields.int "CPU_USAGE_NSEC";
              # systemd: Peak memory usage in bytes
              "systemd.metrics.memory_peak" = fields.int "MEMORY_PEAK";
              # systemd: Number of times the unit has been restarted
              "systemd.n_restarts" = fields.int "N_RESTARTS";
              # systemd: Which unit command failed (ExecStart, ExecStop, etc)
              "systemd.command" = "COMMAND";
              # systemd: Type of exit (killed, exited, dumped, etc)
              "systemd.exit_status" = "EXIT_CODE";
              # systemd: Overall result of unit execution (success, exit-code, signal, etc)
              "systemd.unit_result" = "UNIT_RESULT";
            };
            code = lib.pipe fieldMap [
              (lib.attrsets.mapAttrsToList (
                fieldName: fieldNameOrType:
                let
                  type =
                    if (builtins.typeOf fieldNameOrType) == "string" then
                      fields.string fieldNameOrType
                    else
                      fieldNameOrType;

                in
                type.generate fieldName
              ))
              (lib.concatStringsSep "\n")
            ];

          in
          #vrl
          ''
              event = {
              }

              ${code}
              fields_to_exclude = [
                "__SEQNUM",
                "__SEQNUM_ID",
                "__CURSOR",
                "SYSLOG_TIMESTAMP",
                "__REALTIME_TIMESTAMP",
                "_SOURCE_REALTIME_TIMESTAMP"
              ]

              key_map = {
                # from vector
                "host":["host", "name"],
                "message":["message"],
                "timestamp": ["@timestamp"],

                "_BOOT_ID":["host","boot_id"],
                "_MACHINE_ID":["host", "id"],
                "SYSLOG_IDENTIFIER":["log", "syslog", "appname"],
                "SYSLOG_PID":["log", "syslog", "procid"],
                "SYSLOG_FACILITY":["log", "syslog", "facility", "code"],
                "_RUNTIME_SCOPE": [ "systemd", "runtime_scope"],
                "PRIORITY":["log", "syslog", "priority"],
                "_SYSTEMD_CGROUP":["systemd", "cgroup"],
                "_SYSTEMD_INVOCATION_ID":["systemd", "invocation_id"],
                "_SYSTEMD_SLICE":["systemd", "slice"],
                "_TRANSPORT":["systemd", "transport"],
                "_SYSTEMD_UNIT":["systemd", "unit"],
                "__MONOTONIC_TIMESTAMP":["host","uptime"],
                "JOB_TYPE": ["systemd", "job", "type"],
                "JOB_ID": ["systemd", "job", "id"],
                "JOB_RESULT": ["systemd", "job", "result"],
                "MESSAGE_ID": [ "systemd", "message_id" ],
                "CODE_FUNC": [ "log", "origin", "function" ],
                "CODE_FILE": [ "log", "origin", "file", "name" ],
                #integer
                "CODE_LINE": [ "log", "origin", "file", "line" ],

                "_CAP_EFFECTIVE":["process", "capabilites"],
                "_CMDLINE":["process", "cmd"],
                "_EXE":["process", "executable"],
                "_COMM":["process", "name"],
                #integer?
                "_PID":["process", "pid"],
                "_UID":["process", "uid"],
                "_GID":["process", "gid"],
                "TID": ["process", "threadid"],

                # all integers

                "IO_METRIC_WRITE_OPERATIONS": ["process", "io", "write", "operations"],
                "IO_METRIC_READ_OPERATIONS": ["process", "io", "read", "operations"],
                "IO_METRIC_WRITE_BYTES": ["process", "io", "write", "bytes"],
                "IO_METRIC_READ_BYTES": ["process", "io", "read", "bytes"],

                "IP_METRIC_INGRESS_PACKETS": ["systemd", "metrics", "ip", "ingress", "packets"],
                "IP_METRIC_EGRESS_BYTES": ["systemd", "metrics", "ip", "egress", "bytes"],
                "IP_METRIC_EGRESS_PACKETS": ["systemd", "metrics", "ip", "egress", "packets"],
                "IP_METRIC_INGRESS_BYTES": ["systemd", "metrics", "ip", "ingress", "bytes"],

                "MEMORY_SWAP_PEAK": ["systemd", "metrics", "memory_swap_peak"],
                "CPU_USAGE_NSEC": ["systemd", "metrics", "cpu_usage_nsec"],
                "MEMORY_PEAK": ["systemd", "metrics", "memory_peak"],

                # int
                "EXIT_STATUS": ["process", "exit_code" ],
                "N_RESTARTS": [ "systemd", "n_restarts"],
                # I see ExecStart here. So this might indicate which field of the unit that the command that failed belonged to
                "COMMAND": ["systemd", "command"],
                # this is text
                "EXIT_CODE": ["systemd", "exit_status"],
                # seems to describe what killed the unit
                # I see "exit-code" and "signal"
                "UNIT_RESULT": ["systemd", "unit_result"],

              };


              # https://www.elastic.co/docs/reference/beats/filebeat/filebeat-input-journald
              # ECS


              # TODO:
              #.network.bytes = to_int!(.IP_METRIC_INGRESS_BYTES) + to_int!(.IP_METRIC_EGRESS_BYTES)
              #.network.packets = to_int!(.IP_METRIC_INGRESS_PACKETS) + to_int!(.IP_METRIC_EGRESS_PACKETS)



              for_each(.) -> |key, value| {

                  new_field_name = array(get!(key_map, [key])) ?? null

                  if new_field_name == null {
                    event = set!(event, ["journal", key], value)  
                  } else {
                    event = set!(event, new_field_name, value)  
                  }
              }

              for_each(fields_to_exclude) -> |_key, field_name| {
                  event = remove!(event, [ "journal", field_name ])
              }


              event.host.uptime = del(event.host.uptime)
              #event = set(event, ["host", "uptime"], to_int(to_int(del(event.host.uptime))/1000000))


              . = event

              if !exists(.systemd.invocation_id) && exists(.journal.INVOCATION_ID) {
                .systemd.invocation_id = del(.journal.INVOCATION_ID)
              }

              # If both _SYSTEMD_UNIT and UNIT exists, it means this is a log from systemd
              # EG: starting/stopping/reloading services/logging service resource usage
              if exists(.systemd.unit) && exists(.journal.UNIT) {
                .systemd.parent_unit = del(.systemd.unit)
                .systemd.unit = del(.journal.UNIT)

                if exists(.process) {
                  .process.parent.capabilites = del(.process.capabilites)
                  .process.parent.cmd = del(.process.cmd)
                  .process.parent.executable = del(.process.executable)
                  .process.parent.name = del(.process.name)
                  .process.parent.pid = del(.process.pid)
                  .process.parent.uid = del(.process.uid)
                  .process.parent.gid = del(.process.gid)
                  .process.parent.threadid = del(.process.threadid)
                }
              }

              .service.name = "sshd";

              # Logged when SSH receives a connection attempt for a username that doesn't exist on the system
              pattern = r'^Invalid user (?P<user>\S+) from (?P<ip>[^\s]+) port (?P<port>\d+)$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .user.name = parsed.user
                
                .source.ip = parsed.ip
                .source.address = parsed.ip
                .source.port = to_int!(parsed.port)
                .client = .source
                
                .event.kind = "event"
                .event.category = ["authentication"]
                .event.type = ["info"]
                .event.action = "invalid-user"
                .event.outcome = "failure"

                .network.transport = "tcp"
                .network.protocol = "ssh"
                .network.direction = "ingress"
                
                if contains(to_string!(parsed.ip), ":") {
                  .network.type = "ipv6"
                } else {
                  .network.type = "ipv4"
                }
                
                
                .related.ip = [parsed.ip]
                .related.user = [parsed.user]
              }

              # Logged when SSH successfully authenticates a user via public key
              pattern = r'^Accepted publickey for (?P<user>\S+) from (?P<ip>[^\s]+) port (?P<port>\d+) ssh2: (?P<key_type>RSA|DSA|ECDSA|ED25519) (?P<hash_algo>MD5|SHA256|SHA1):(?P<hash>.+)$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .user.name = parsed.user
                
                .source.ip = parsed.ip
                .source.address = parsed.ip
                .source.port = to_int!(parsed.port)
                .client = .source
                
                .event.kind = "event"
                .event.category = ["authentication"]
                .event.type = ["start"]
                .event.action = "publickey-accepted"
                .event.outcome = "success"
                
                .network.transport = "tcp"
                .network.protocol = "ssh"
                
                if contains(to_string!(parsed.ip), ":") {
                  .network.type = "ipv6"
                } else {
                  .network.type = "ipv4"
                }
                
                # Non-standard ECS fields
                .ssh.key_type = parsed.key_type
                .ssh.hash_algorithm = parsed.hash_algo
                
                if parsed.hash_algo == "SHA256" {
                  .tls.client.hash.sha256 = parsed.hash
                } else if parsed.hash_algo == "MD5" {
                  .tls.client.hash.md5 = parsed.hash
                } else if parsed.hash_algo == "SHA1" {
                  .tls.client.hash.sha1 = parsed.hash
                }
                
                .related.ip = [parsed.ip]
                .related.user = [parsed.user]
                .related.hash = [parsed.hash]
              }

              # Logged when PAM successfully opens a new session for an authenticated user
              pattern = r'^pam_unix\(sshd:session\): session opened for user (?P<user>\S+)\(uid=(?P<uid>\d+)\) by \(uid=(?P<by_uid>\d+)\)$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .user.name = parsed.user
                .user.id = parsed.uid
                
                .process.parent.user.id = parsed.by_uid
                
                .event.kind = "event"
                .event.category = ["authentication", "session"]
                .event.type = ["start"]
                .event.action = "session-opened"
                .event.outcome = "success"
                
                .related.user = [parsed.user]
              }

              # Logged when SSH daemon accepts an incoming TCP connection
              pattern = r'^Connection from (?P<src_ip>[^\s]+) port (?P<src_port>\d+) on (?P<dst_ip>[^\s]+) port (?P<dst_port>\d+) rdomain "(?P<rdomain>.*)"$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .source.ip = parsed.src_ip
                .source.address = parsed.src_ip
                .source.port = to_int!(parsed.src_port)
                .client = .source
                
                .destination.ip = parsed.dst_ip
                .destination.address = parsed.dst_ip
                .destination.port = to_int!(parsed.dst_port)
                .server = .destination
                
                .event.kind = "event"
                .event.category = ["network"]
                .event.type = ["connection", "start"]
                .event.action = "connection-accepted"
                .event.outcome = "success"
                
                .network.transport = "tcp"
                .network.protocol = "ssh"
                .network.direction = "ingress"
                
                if contains(to_string!(parsed.src_ip), ":") {
                  .network.type = "ipv6"
                } else {
                  .network.type = "ipv4"
                }
                
                
                # Non-standard ECS field (OpenBSD routing domain)
                .ssh.rdomain = parsed.rdomain
                
                .related.ip = [parsed.src_ip, parsed.dst_ip]
              }

              # Logged when SSH closes a connection due to authentication failure (invalid user)
              pattern = r'^Connection closed by invalid user (?P<user>\S+) (?P<ip>[^\s]+) port (?P<port>\d+) \[(?P<auth_stage>preauth|postauth)\]$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .user.name = parsed.user
                
                .source.ip = parsed.ip
                .source.address = parsed.ip
                .source.port = to_int!(parsed.port)
                .client = .source
                
                .event.kind = "event"
                .event.category = ["authentication"]
                .event.type = ["end", "denied"]
                .event.action = "connection-closed"
                .event.outcome = "failure"
                
                .network.transport = "tcp"
                .network.protocol = "ssh"
                
                if contains(to_string!(parsed.ip), ":") {
                  .network.type = "ipv6"
                } else {
                  .network.type = "ipv4"
                }
                
                
                # Non-standard ECS field
                .ssh.auth_stage = parsed.auth_stage
                
                .related.ip = [parsed.ip]
                .related.user = [parsed.user]
              }
              # Logged when SSH closes a connection during authentication process (user exists but auth incomplete/failed)
              pattern = r'^Connection closed by authenticating user (?P<user>\S+) (?P<ip>[^\s]+) port (?P<port>\d+) \[(?P<auth_stage>preauth|postauth)\]$'

              parsed, err = parse_regex(.message, pattern)

              if err == null {
                .user.name = parsed.user
                
                .source.ip = parsed.ip
                .source.address = parsed.ip
                .source.port = to_int!(parsed.port)
                .client = .source
                
                .event.kind = "event"
                .event.category = ["authentication"]
                .event.type = ["end", "denied"]
                .event.action = "connection-closed"
                .event.outcome = "failure"
                
                .network.transport = "tcp"
                .network.protocol = "ssh"
                
                if contains(to_string!(parsed.ip), ":") {
                  .network.type = "ipv6"
                } else {
                  .network.type = "ipv4"
                }
                
                
                # Non-standard ECS field
                .ssh.auth_stage = parsed.auth_stage
                
                .related.ip = [parsed.ip]
                .related.user = [parsed.user]
              }
            # Logged when SSH finds and accepts a matching public key from the authorized_keys file
            pattern = r'^Accepted key (?P<key_type>RSA|DSA|ECDSA|ED25519) (?P<hash_algo>MD5|SHA256|SHA1):(?P<hash>\S+) found at (?P<file_path>.+):(?P<line>\d+)$'

            parsed, err = parse_regex(.message, pattern)

            if err == null {
              .event.kind = "event"
              .event.category = ["authentication"]
              .event.type = ["info"]
              .event.action = "key-accepted"
              .event.outcome = "success"
              
              .file.path = parsed.file_path
              .file.line = to_int!(parsed.line)
              
              # Non-standard ECS fields
              .ssh.key_type = parsed.key_type
              .ssh.hash_algorithm = parsed.hash_algo
              
              if parsed.hash_algo == "SHA256" {
                .tls.client.hash.sha256 = parsed.hash
              } else if parsed.hash_algo == "MD5" {
                .tls.client.hash.md5 = parsed.hash
              } else if parsed.hash_algo == "SHA1" {
                .tls.client.hash.sha1 = parsed.hash
              }
              
              .related.hash = [parsed.hash]
            }

          '';
      };

      sinks.elasticsearch = {
        type = "elasticsearch";
        inputs = [ "parse_sshd" ];
        endpoints = [ "https://elastic.${config.hush.primarySLD}:9200" ];
        mode = "data_stream";
        # adds and syncs the datastream.* fields
        #data_stream.sync_fields = true;
        data_stream.type = "logs";
        data_stream.dataset = "mizora.sshd";
        data_stream.namespace = "%Y-%m";
        #bulk.index = "logs-mizora-sshd-%Y-%m";
        # Optional: use secrets for auth
        auth.strategy = "basic";
        auth.user = "\${ELASTIC_USERNAME}";
        auth.password = "\${ELASTIC_PASSWORD}";
      };
    };
  };
}
