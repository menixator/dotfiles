journalctl -k --dmesg --output=json --follow | lines |
each {
  |line|
  let log_entry = $line | str trim | from json

  let parse = ["refused connection: " "talos: " "refused packet: "] | each { $log_entry.MESSAGE  | str starts-with $in } | any { $in };
  if ($parse) {
    echo $log_entry.MESSAGE
    let  in_start = $log_entry.MESSAGE | str index-of  "IN="
    let fields = ($log_entry.MESSAGE | str substring $in_start.. | split row " ")

    let fields = $fields | filter { ( $in | str index-of "=" ) != -1 }
    | each { parse "{key}={value}" } | reduce --fold {} {|val, acc|  $acc | upsert ($val | get 0.key) ($val | get 0.value) }

    let src = $fields.SRC + if $fields.SPT? != null { ":" + $fields.SPT } else { "" }
    let dst = $fields.DST + if $fields.DPT? != null { ":" + (match $fields.DPT { "443" => "HTTPS", "80" => "HTTP", "22" => "SSH", "23" => "TELNET", _ => $fields.DPT } ) } else { "" }
    print $"($fields.PROTO) ($src) -> ($dst)"

  }
}

