def main [variables: string] {
  let variables = open $variables | from json

  let config = open $variables.configuration_file

  # when ssl is enabled, this property should be true
  let use_https = ($config | get xpack?.security?.http?.ssl?.enabled? | default false)
  let https_host = ($config | get http?.publish_host | default null)
  if $https_host == null {
    print "if `xpack.security.http.ssl.enabled` is `true`, an `http.publish_host` is required to configure users"
    exit 1
  }

  let proto = if $use_https { "https" } else { "http" }

  # find the host that elastic is listening at
  # defaulting to other config keys that can also set it
  let http_host = ($config | get http?.bind_host?) |  default ($config | get http?.host?) | default ($config | get network?.bind_host?) | default ($config | get network?.host?) | default null
  # find http port. Defaulting to 9200-9300 which is elastic's default
  let http_port = ($config | get http?.port?) | default "9200-9300"         

  # parsing the port/port-range
  let port_parse_result = $http_port | into string | parse --regex r#'^(?<port>\d+)$|^(?<start>\d+)\s*-\s*(?<end>\d+)$'# | get 0? | default null;

  if $port_parse_result == null {
    print "invalid http port"
    exit 1
  }

  # convert it to an object
  let final_http_port = do {
    if ($port_parse_result.port | is-empty) {
      $port_parse_result | reject port | merge { type: "port-range" }
    } else {
      $port_parse_result | reject start end | merge { type: "port" }
    }
  }

  mut final_candidate = null
  mut rejected = []
  loop {
    # Get a filtered ss list
    let res = echo "cgroup = /system.slice/elasticsearch.service" | ss -tln -F- | complete
    # If its a non-zero exit code, that means the cgroup does not exist. (The service is down)
    if $res.exit_code != 0 {
      print "could not find cgroup: '/system.slice/elasticsearch.service'"
      exit 1
    }
    # parse ss output
    let ports = $res.stdout 
        | from ssv --minimum-spaces 1  
        | rename state rx-q tx-q local peer 
        | select local 
        | each {
          $in.local | parse --regex "^(?<ip>.+):(?<port>.+)$" 
        } 
        | each { into record }
        # map ipv4-mapped-ipv6 addresses back into ipv4
        | update ip {|row|
          $row.ip | parse "[::ffff:{host}]" | get 0?.host? | default $row.ip
        }

    # filter the addresses it could potentially be.
    let candidate_addrs = $ports | filter {|addr|
      let port = $addr.port
      if $final_http_port.type == "port" and $final_http_port.port == $port {
        return true
      } else if $final_http_port.type == "port-range" and $port >= $final_http_port.start  and $port < $final_http_port.end {
        return true
      }
      return false
    }
    # cloning this mutable variable because you cannot use mutable variables in closures in nu
    let rejected_clone = $rejected

    # check if any of the listening ports are http
    let results = $candidate_addrs 
      | upsert host { |addr| $"(if $proto == "https" { $https_host } else { $addr.ip }):($addr.port)" } 
      # do not try an already rejected option
      | filter {|candidate| not ( $candidate.host in $rejected_clone )} 
      | upsert is-elasticsearch {|candidate|
        is-elasticsearch $"($proto)://($candidate.host)"
      }

    # get the first candidate
    let potential_candidate = $results | where is-elasticsearch == "yes" | get 0?.host? | default null
    # break out of loop if there was a candidate
    if $potential_candidate != null {
      $final_candidate = $potential_candidate
      break
    }
    # update rejected
    $rejected = $rejected ++ ($results | where is-elasticsearch == "no" | get host)
    sleep 1sec
  }
  let url = $"($proto)://($final_candidate)"

  print $"final url: ($url)"

  let auth = open $variables.passwords_file  | transpose | rename name password

  $auth | each {|user|
    let res = echo $"($user.password)\n($user.password)" | elasticsearch-reset-password -b -i -u $user.name --url $url | complete
    
    if $res.exit_code == 0 {
      print $"updated the password of '($user.name)' successfully"
    } else {
      print $"failed to update the password of '($user.name)'"
      print $res
    }
  }
}

# a function to check if a given url is hosting an elastic instance
def is-elasticsearch [url:string] { 
    try {
      print checking $url
      let res = http get --insecure --max-time 1sec --full --allow-errors $url
      # if its a successful request and 401 is returned, its likely elastic
      if $res.status == 401 { "yes" } else { "no" }
    } catch {|err|
      match $err.msg {
        "Network failure" => { "maybe"} 
        # I/O errors will be thrown on elastic's transport port
        "I/O error" => { "no"} 
      }
    }
}

