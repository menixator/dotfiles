use std log

export-env {
    use std log
    let IS_INTERACTIVE = (not (is-terminal --stdin))
    $env.NU_LOG_LEVEL = if $IS_INTERACTIVE {
        "DEBUG"
    } else {
        $env.NU_LOG_LEVEL? | default "INFO"
    }
    $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"
}

export def --wrapped main [name: string, ...args: string] {
    let piped = if ($in | is-not-empty) {
        $in
    } else {
        null
    }
    let full_command = [$name ...$args] | str join " "

    log debug $"running command '($full_command)'"
    let result = try {
        if ($piped | is-empty) {
            run-external $name ...$args | complete
        } else {
            $piped | run-external $name ...$args | complete
        }
    } catch {|err|
        let name_span = (metadata $name).span
        let args_span = (metadata $args).span
        let span = {
            start: ([$name_span.start $args_span.end] | math min)
            end: ([$name_span.end $args_span.end] | math max)
        }
        return (error make ($err | upsert label.span $span | upsert label.text (($err.json | from json) | get labels.text | str join "\n")))
    }

    if $result.exit_code != 0 {
        let name_span = (metadata $name).span
        let args_span = (metadata $args).span
        let span = {
            start: ([$name_span.start $args_span.end] | math min)
            end: ([$name_span.end $args_span.end] | math max)
        }

        def stringify-std-stream [name: string, output: string] {
            if ($output | str trim) == "" {
                return $in
            }
            $in | append $"($name):" | append ($output | split row "\n" | each { "  " + ($in | str trim) })
        }

        let output = [] | stringify-std-stream "stdout" $result.stdout | stringify-std-stream "stderr" $result.stderr | do {
            if $in != [] {
                return $in
            }
            ["<no output>"]
        } | str join "\n"

        return (
      error make {
        msg: $"command '($full_command)' failed with exit code: ($result.exit_code)"
        label: {
          text: $output
          span: $span
        }
      }
    )
    }
    return $result.stdout
}
