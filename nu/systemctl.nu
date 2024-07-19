use std log
#  [done] find real name of service
#  map ss -> systemd service
#  wrap journalctl to make it respect aliases


# Escapes a systemd-escaped string
def sysd-unescape [str:string] {
  systemd-escape -u -- $str | complete | get stdout | str trim 
}
def "sysd list" [] {
 (systemctl list-units --output json --all | from json | each { |i| $i | into record }
 #| upsert raw_unit_name { |i| $i.unit} | update unit { |i| sysd-unescape $i.unit }
 )
}

let service_names = sysd list | select unit 

def "sysd show" [$pat: string] {
 # aliases work here
 systemctl show --no-pager $pat | lines | each {parse "{key}={value}" | into record} | reduce -f {} {|it, acc| $acc | upsert $it.key $it.value } 
}

#resolvesan alias to a service id
def "sysd resolve" [$pat:string] {
  log debug $"pattern is '($pat)'"
  log debug $"running systemctl show --no-pager --property=Id ($pat)"
  let id = systemctl show --no-pager --property=Id $pat | parse "Id={id}" | get id | first| str trim
  log debug $"got id '($id)'"
  
  # TODO: stop using list.
  let found_service = sysd list | where unit == $id
  log debug $"found service ($found_service)"
  
  if ($found_service | length) == 0 {
    let span = (metadata $pat).span; 
    error make {
      msg: "invalid service name/alias",
      label: {
        text: "service name/alias provided here",
        span: $span
      }
    }
  } else {
    $id
  }
}

# get main pid of a systemd service
def "sysd pid" [$pat:string] {
  let resolved_service_name = sysd resolve $pat
  systemctl show --property MainPID --value $pat | str trim | into int
}


def "sysd invocations" [$pat:string] {
  let resolved_service_name = sysd resolve $pat
  log debug $"resolved service name ($resolved_service_name)"

  #(journalctl -ojson -unftables.service JOB_TYPE="stop" + JOB_TYPE="start" | from json -o )
  # TODO: --this-boot to limit?
  # TODO: --lines 2 --this-boot --grep "^Starting" to make it more robuts
  journalctl -ojson -u $resolved_service_name JOB_TYPE=start |
    from json -o  |
    # systemd prints two JOB_TYPE=start messages
    # one "Starting" and another "Started"
    # the Starting one is the one we want. It wont have the JOB_RESULT
    where {|i| "JOB_RESULT" not-in $i } |
    upsert TIMESTAMP {|i|
      # syslog timestamps are in microseconds
      # nu needs nanoseconds
      let timestamp = $i._SOURCE_REALTIME_TIMESTAMP + "000" | into datetime -z l 

      # all hail the one true timestamps
      let iso_8601_date = $timestamp | format date "%+"

      # the phlebian timestamp cause why not? its easy to add
      let human_time = $timestamp | date humanize

      $"($iso_8601_date) \(($human_time)\)"
    } | select INVOCATION_ID TIMESTAMP
}


# lsof gives applications bound <ip>%<interface>:<port> style incorrectly
# and I can't be bothered to read the slop that is its manpage
#def "sss" [] {
#  # https://unix.stackexchange.com/questions/26887
#    let lsof_udp_output = sudo lsof -iUDP -P -F np 
#
#    let lsof_tcp_output = sudo lsof -iTCP -sTCP:LISTEN -P -n -F np
#
#    let process_lsof_output = { |proto, span|{ |it, acc| 
#    
#    let key = $it | split chars | get 0
#    let value = $it | split chars | range 1.. | str join
#    match $key {
#      "p" => {
#        let pid = $value
#        $acc | merge { pid : $pid }
#      },
#      "n" => {
#        let pid = $acc | get pid
#        $acc | merge { table : ($acc.table | insert 0 ( { addr: $value, proto: $proto, pid: $pid } | into record) )
#        }
#      },
#
#        _ => {
#          error make {
#              msg: $"lsof produced invalid output "
#              label: {
#                  text: "lsof called here"
#                  span: $span
#              }
#          }
#        }
#    }
#    }
#  }
#
#  let $tcp = $lsof_tcp_output |str trim | lines | reduce --fold { table : [] } (  do $process_lsof_output "tcp" (metadata $lsof_tcp_output).span ) | get table
#  let $udp = $lsof_udp_output |str trim | lines | reduce --fold { table : [] } (  do $process_lsof_output "udp" (metadata $lsof_udp_output).span ) | get table
#  $tcp | merge $udp
#
#}

def "bound" [] {
  let bound_ports = sudo ss -tlnpu -O 
    | tail -n +2 
    | awk 'BEGIN { OFS="\t" } {print $1,$2,$3,$4,$5,$6,$7}' 
    | from tsv  --noheaders  
    | rename proto state rx_q tx_q local peer processes 
    | update processes { 
        parse --regex '\("(?P<process_name>.+?)",pid=(?P<pid>\d+),fd=(?P<fd>\d+)\)' | each { into record }
    }
  $bound_ports
}

def cgroups_list [] {
  # TODO: catch errors here
  run-external "ps" "ax" "-opid,ppid,unit,uunit,cgroup" --redirect-combine  
    | from ssv --minimum-spaces 1 
    | rename pid ppid unit uunit cgroup
}

def "sysd service-by-pid" [$pid:string] {
  let span = (metadata $pid).span

  let $mk_err_invalid_pid = {
    error make {
      msg: "invalid pid",
      label: {
        text: "pid provided here",
        span: $span
      }
    }
  }

  let $result = systemctl status $pid --no-pager --lines 0 | complete

  if $result.exit_code != 0 {
    do $mk_err_invalid_pid
  }

  let $matches =  $result.stdout | lines | first | parse --regex " (?P<service_id>.+?) -" 
  $matches
  match $matches {
    [{ $service_id }] => $service_id,
    _ => {
      do $mk_err_invalid_pid
    }
  }
}

# given a systemd scope try to find a systemd service that created it by
# traversing up the process hierachy .cgroups generally adhere to some form of
# hierachy but it appears podman containers get created out of tree
def resolve_scope_to_unit [$start_pid: string, $scope: string] {

  mut pid = $start_pid
  let cgroups = cgroups_list | where unit != "-" or uunit != "-"

  while true {
    match ($cgroups | where pid == $pid) {
      [ { $ppid, $unit, $uunit} ] => {

        let unit_name = $unit;

        # if system unit is empty, use user unit
        if $unit == "-" {
          unit_name = $uunit;
        }

        if $unit_name ends-with ".service" {
          return $unit_name
        }
        $pid = $ppid


        match ($unit_name | parse "{username}@{user_id}.scope") {
          { $username, $user_id } => {
            return $unit_name
          }

          _ => {
            
          }
        }


        log debug $"new unit id is '($unit_name)'"
        log debug $"new pid is '($pid)'"
      },

      _ => {
        "yikes"
      }
    }
  }

}

bound | each { update processes { upsert unit {|e| sysd service-by-pid $e.pid } } } 
