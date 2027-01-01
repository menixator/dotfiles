use std/log

export-env {
    $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"
    $env.NU_LOG_LEVEL = "DEBUG"
}
const BUILT_IN_USERS = [
    "elastic"
    "apm_system"
    "kibana_system"
    "logstash_system"
    "beats_system"
    "remote_monitoring_user"
    "kibana"
]

def main [variables_file: string] {
    log info $"loading variables from '($variables_file)'"

    if not ($variables_file | path exists) {
        log error "variables file does not exist"
        exit 1
    }

    let variables = open $variables_file

    let auth = open-yaml-or-json "passwords" $variables.auth.passwordsFile | transpose | rename name password | each {|user| 
    if ($user.password | str starts-with "base64:") {
      $user | merge { password: ($user.password |  str substring ("base64:" | str length).. | decode base64 | decode) }
    } else {
      $user
    }
  } | each {|user| 
    if ($user.password | str contains "\n") {
      log error $"user '($user.name)' has a password with a newline. This is invalid."
      exit 1
    }
    $user
  }

    let is_elastic_user_enabled = "elastic" in $variables.auth.enabledReservedUsers
    let elastic_credentials = if $is_elastic_user_enabled {
        $auth | where name == "elastic" | get 0
    } else {
        null
    }
    let has_elastic_password = $is_elastic_user_enabled and ($elastic_credentials | is-not-empty)

    let elastic_password_required = (
    ($variables.auth.roles | is-not-empty)
    or ($variables.auth.users | is-not-empty)
  )

    if (not $has_elastic_password) and $elastic_password_required {
        log error $"a password for the user 'elastic' is required to be set to setup normal users and roles. no password for 'elastic' was found in '($variables.auth.passwordsFile)'"
        exit 1
    }

    let url = find-elasticsearch $variables.configurationFile

    let reserved_users_no_password = $variables.auth.enabledReservedUsers | where $it not-in ($auth | get name)

    if ($reserved_users_no_password | is-not-empty) {
        log error $"some reserved users ($reserved_users_no_password) have no password provided."
        exit 1
    }

    if $has_elastic_password {
        ($auth | where name == "elastic") | elastic-reset-password-cli $url
        (
            $auth
            | where name in $BUILT_IN_USERS and name != "elastic" and name in $variables.auth.enabledReservedUsers
        ) | elastic-reset-password-http $url $elastic_credentials

        # disable the users that exist on elastic but does not in auth.enabledReservedUsers
        let users = (
      (
        http get
        --insecure
        --full
        --user $elastic_credentials.name --password $elastic_credentials.password
        ($url | url parse | update path "/_security/user" | url join)
      )
      | get body
    )

        let enabled_builtin_users = (
            $users
            | transpose name config
            | where config.enabled == true and name in $BUILT_IN_USERS
        ) | get name
        let disabled_builtin_users = (
            $users
            | transpose name config
            | where config.enabled == false and name in $BUILT_IN_USERS
        ) | get name

        $enabled_builtin_users | where $it not-in $variables.auth.enabledReservedUsers | each {|user_name|
      elastic-disable-user $url $elastic_credentials $user_name
    }

        $disabled_builtin_users | where $it in $variables.auth.enabledReservedUsers | each {|user_name|
      elastic-enable-user $url $elastic_credentials $user_name
    }
    } else {
        (
            $auth
            | where name in $BUILT_IN_USERS and name in $variables.auth.enabledReservedUsers
        ) | elastic-reset-password-cli $url
    }

    # role management
    let res = (
    http get
    --insecure
    --full
    --user $elastic_credentials.name --password $elastic_credentials.password
    ($url | url parse | update path "/_security/role" | url join)
  )

    let managed_roles_to_delete = (
    $res
    | get body
    | transpose name properties
    | where properties.metadata?.managedBy? == "nix"
    | get name
    | where $it not-in ($variables.auth.roles | columns)
  )

    if ($managed_roles_to_delete | is-not-empty) {
        log info $"deleting the roles: ($managed_roles_to_delete)"
        let res = (
      http delete
      --insecure
      --full
      --user $elastic_credentials.name --password $elastic_credentials.password
      --content-type application/json
      --data {
        names: $managed_roles_to_delete
      }
      ($url | url parse | update path "/_security/role" | url join)
    )

        if ($res.body.errors? | is-not-empty) {
            log error "failed to delete roles"
            log error $"request.body: ($res.body | to json)"
            exit 1
        } else {
            log info "successfully deleted the roles"
        }
    }

    if ($variables.auth.roles | is-not-empty) {
        #  bulk create/update roles was added in 8.15.0
        let bulk_create_roles_body = $variables.auth.roles | transpose | rename name config | update config {|role|
      let role_properties_from_file = if $role.config.propertiesFile != null {
        open-yaml-or-json $"role properties for '($role.name)'" $role.config.propertiesFile
      } else { {} }

      $role_properties_from_file | merge deep $role.config.properties | merge deep {metadata : {managedBy: "nix"}}
    } | transpose --ignore-titles -r -d

        let bulk_create_roles_url = $url | url parse | update path "/_security/role" | url join

        let res = (
      http post
      --insecure
      --full
      --user $elastic_credentials.name --password $elastic_credentials.password
      --content-type application/json
      $bulk_create_roles_url
      {
        roles: $bulk_create_roles_body
      }
    )
        if ($res.body.errors? | is-not-empty) {
            log error "failed to create roles"
            log error $"request.body: ($res.body | to json)"
            exit 1
        }

        log info "successfully created roles"
    }

    # user management

    let res = (
    http get
    --insecure
    --full
    --user $elastic_credentials.name --password $elastic_credentials.password
    ($url | url parse | update path "/_security/user" | url join)
  )

    let managed_users_to_delete = (
    $res
    | get body
    | transpose name properties
    | where properties.metadata?.managedBy? == "nix"
    | where name not-in ($variables.auth.users | columns) and ( ( $variables.auth.disableUsersInsteadOfDeleting  and properties.enabled == false ) or true ) 
    | get name
  )

    if ($managed_users_to_delete | is-not-empty) {
        log info $"deleting the users: ($managed_users_to_delete)"
        $managed_roles_to_delete | each {|user_name|
      {
        if $variables.auth.disableUsersInsteadOfDeleting {
          elastic-disable-user $url $elastic_credentials $user_name
        } else {
          elastic-delete-user $url $elastic_credentials $user_name
        }
      }
    }
        log info "successfully deleted the users"
    }

    $variables.auth.users | transpose | rename name config | each {|user|
    let propertiesFromFile = if ($user.config.propertiesFile | is-not-empty) { open-yaml-or-json $"properties file for '($user.name)'" $user.config.propertiesFile } else { {} }
    let passwordFromFile = if ($user.config.propertiesFile | is-not-empty) { open --raw $user.config.passwordFile } else { null }
    let properties = $user.config.properties

    let final_password = ($auth | where name == $user.name | get 0?.password) | default $passwordFromFile | default $properties.password?
    if ($final_password | is-empty) {
      log error $"user '($user.name)' has no password provided"
      exit 1
    }

    if (not (($propertiesFromFile.password? | is-not-empty) xor ($passwordFromFile | is-not-empty) xor ($auth | where name == $user.name | is-not-empty))) {
      log error $"user '($user.name)' has passwords specified from multiple sources. Check auth.users.\"($user.name)\".passwordsFile, auth.users.\"($user.name)\".propertiesFile as well as auth.passwordsFile. Use one to configure it"
      exit 1
    }

    elastic-create-or-update-user $url $elastic_credentials $user.name (
      $propertiesFromFile | merge deep $properties | merge deep {
        password: $final_password
        metadata: {
          managedBy: "nix"
        }
      }
    )
  }
}

def elastic-enable-user [url: string, credentials: record, user_name: string] {
    log info $"enabling user '($user_name)'"
    let res = (
    http post 
    --insecure 
    --full 
    --user $credentials.name 
    --password $credentials.password 
    ($url | url parse | update path ("/_security/user" | path join $user_name | path join "_enable") | url join)
    ""
  )
    log info $"successfully enabled user '($user_name)'"
}

def elastic-disable-user [url: string, credentials: record, user_name: string] {
    log info $"disabling user '($user_name)'"
    let res = (
    http post 
    --insecure 
    --full 
    --user $credentials.name 
    --password $credentials.password 
    ($url | url parse | update path ("/_security/user" | path join $user_name | path join "_disable") | url join)
    ""
  )
    log info $"successfully disabled user '($user_name)'"
}

def elastic-delete-user [url: string, credentials: record, user_name: string] {
    log info $"deleting user'($user_name)'"
    let res = (
    http delete
    --insecure
    --full
    --user $credentials.name --password $credentials.password
    --content-type application/json
    ($url | url parse | update path ("/_security/user" | path join $user_name) | url join)
  )
    log info $"successfully deleted user '($user_name)'"
}

def elastic-reset-password-cli [url: string] {
    $in | each {|user|
    log info $"updating the password of '($user.name)' via elastic-reset-password"
    let res = echo $"($user.password)\n($user.password)" | elasticsearch-reset-password -b -i -u $user.name --url $url | complete

    if $res.exit_code == 0 {
      log info $"updated the password of '($user.name)' successfully"
    } else {
      log error $"failed to update the password of '($user.name)'"
      print $res
      exit 1
    }
  }
}

def elastic-create-or-update-user [
    url: string
    credentials: record
    user_name: string
    properties: record
] {
    log info $"creating/updating '($user_name)' via http api"
    let res = (
    http post
    --insecure
    --full
    --allow-errors
    --user $credentials.name --password $credentials.password
    --content-type application/json
    ($url | url parse | update path ("/_security/user" | path join $user_name) | url join)
    $properties
  )

    if $res.status != 200 {
        log info $"failed to create/update '($user_name)' via http api"
        print ($res.body | to json)
        exit 1
    }
}

def elastic-reset-password-http [url: string, credentials: record] {
    $in | each {|user|
    log info $"updating the password of '($user.name)' via http api"
    let res = (
      http post
      --insecure
      --full
      --user $credentials.name --password $credentials.password
      --content-type application/json
      ($url | url parse | update path ("/_security/user" | path join $user.name | path join "_password") | url join)
      {
        password: $user.password
      }
    )
  }
}

# a function to check if a given url is hosting an elastic instance
def is-elasticsearch [url: string] {
    try {
        print checking $url
        let res = http get --insecure --max-time 1sec --full --allow-errors $url
        # if its a successful request and 401 is returned, its likely elastic
        if $res.status == 401 { "yes" } else { "no" }
    } catch {|err|
        match $err.msg {
            "Network failure" => { "maybe" }
            # I/O errors will be thrown on elastic's transport port
            "I/O error" => { "no" }
        }
    }
}

def open-yaml-or-json [type: string, file: string] {
    log info $"loading ($type) from '($file)'"

    if not ($file | path exists) {
        log error $"file '($file)' does not exist"
        exit 1
    }

    let file = $file
    if not ($file | path exists) {
        log error $"file '($file)' does not exist"
        exit 1
    }

    let parsed_file_path = $file | path parse

    let file_type = $parsed_file_path | get extension | str lowercase

    if ($file_type | is-not-empty) {
        log info $"file '($file)' has extension ($file_type)"
    }

    match (

    ) {
        "yaml" | "json" => {
            try {
                let file_data = open $file
            } catch {|err|
                log error $"failed to open '($file)'"
                error make $err
            }
        }
        _ => {
            let file_data_as_json = try {
                log info $"trying to open file '($file)' as json"
                let file_data_as_json = open --raw $file | from json
                log info $"successfully opened file '($file)' as json"
                $file_data_as_json
            } catch {|err|
                log error $"failed to open file '($file)' as json due to '($err.message)'"
                null
            }
            if $file_data_as_json != null {
                return $file_data_as_json
            }

            let file_data_as_yaml = try {
                log info $"trying to open file '($file)' as yaml"
                let file_data_as_yaml = open --raw $file | from yaml
                log info $"successfully opened file '($file)' as yaml"
                $file_data_as_json
            } catch {|err|
                log error $"failed to open file '($file)' as yaml due to '($err.message)'"
                log error $err.rendered
                null
            }

            if $file_data_as_yaml != null {
                return $file_data_as_yaml
            }

            log error $"failed to open file '($file)' as yaml or json"
            exit 1
        }
    }
}

def find-elasticsearch [configuration_file: string] {
    log info $"loading Elasticsearch config from '($configuration_file)'"

    let config = open $configuration_file

    # when ssl is enabled, this property should be true
    let use_https = $config | get xpack?.security?.http?.ssl?.enabled? | default false

    # TODO: http.publish_host can be null
    let https_host = $config | get http?.publish_host | default null
    if $https_host == null {
        print "if `xpack.security.http.ssl.enabled` is `true`, an `http.publish_host` is required to configure users"
        exit 1
    }

    let proto = if $use_https { "https" } else { "http" }

    # find the host that elastic is listening at
    # defaulting to other config keys that can also set it
    let http_host = ($config | get http?.bind_host?) | default ($config | get http?.host?) | default ($config | get network?.bind_host?) | default ($config | get network?.host?) | default null
    # find http port. Defaulting to 9200-9300 which is elastic's default
    let http_port = ($config | get http?.port?) | default "9200-9300"

    # parsing the port/port-range
    let port_parse_result = $http_port | into string | parse --regex r#'^(?<port>\d+)$|^(?<start>\d+)\s*-\s*(?<end>\d+)$'# | get 0? | default null

    if $port_parse_result == null {
        print "invalid http port"
        exit 1
    }

    # convert it to an object
    let final_http_port = do {
        if ($port_parse_result.port | is-empty) {
            $port_parse_result | reject port | merge {type: "port-range"}
        } else {
            $port_parse_result | reject start end | merge {type: "port"}
        }
    }

    mut final_candidate: any = null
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
      } else if $final_http_port.type == "port-range" and $port >= $final_http_port.start and $port < $final_http_port.end {
        return true
      }
      return false
    }
        # cloning this mutable variable because you cannot use mutable variables in closures in nu
        let rejected_clone = $rejected

        # check if any of the listening ports are http
        let results = $candidate_addrs
        | upsert host {|addr| $"(if $proto == "https" { $https_host } else { $addr.ip }):($addr.port)" }
        # do not try an already rejected option
        | filter {|candidate| not ($candidate.host in $rejected_clone) }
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

    log info $"final url: ($url)"
    return $url
}
