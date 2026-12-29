# requires v0.91 for tee
# requires gunzip

use std/log

module maxmind {
    # https://www.maxmind.com/en/accounts/1050909/geoip/downloads
    # https://dev.maxmind.com/geoip/updating-databases#directly-downloading-databases
    # curl -O -J -L -u YOUR_ACCOUNT_ID:YOUR_LICENSE_KEY 'https://download.maxmind.com/geoip/databases/GeoIP2-City-CSV/download?suffix=zip'
}

# other sources I could add
# https://www.wireshark.org/download/automated/data/manuf

export def "talos prepare cache" [additional: string] {
    let cache_dir = $env.TALOS_CACHE_PATH

    let full_path = $cache_dir | path join $additional

    if not ($full_path | path exists) {
        mkdir $full_path
    }
    return $full_path
}

export def "talos prepare tmp" [additional: string] {
    let cache_dir = $env.TALOS_TMP_PATH

    let full_path = $cache_dir | path join $additional

    if not ($full_path | path exists) {
        mkdir $full_path
    }
    return $full_path
}

export-env {
    use std/log
    let TALOS_DEBUG = (is-terminal --stdin)

    $env.TALOS_CACHE_PATH = if $TALOS_DEBUG { "/tmp/talos-cache/" } else { "/var/cache/talos/" }
    $env.TALOS_TMP_PATH = "/tmp/talos/"
    $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"
    $env.NU_LOG_LEVEL = if $TALOS_DEBUG {
        "DEBUG"
    } else {
        $env.NU_LOG_LEVEL? | default "INFO"
    }
}

export module icloud-relay {
    const URL = "https://mask-api.icloud.com/egress-ip-ranges.csv"

    def get_filename [etag: string] {
        $"icloud-relay-egress-ip-ranges.($etag).csv"
    }

    def get_meta [] {
        log debug ([fetching etag from $"'($URL)'"] | str join " ")

        let etag = curl -I -s -o /dev/null -w '%header{etag}' $URL | str trim -lr --char='"'

        if $etag == null {
            log error "failed to get etag"
            return null
        }

        let etag = $etag | str trim -c '"' -lr
        log debug ([etag is $etag] | str join " ")

        let filename = get_filename $etag
        {
            url: $URL
            tmp_filename: $filename
            cache_filename: $filename
            initial_schema: {
                range: str
                country: str
                node_name: str
                city: str
                _: str
            }
            sort_keys: [country family node_name range city]
            cache_key: $etag
        }
    }

    export def serializer [] {
        {
            serialize: {|df| append (
          $df | polars group-by [
            (polars col country)
            (polars col family) 
          ] 
          | polars agg [
            (polars col range)
            (polars col node_name)
            (polars col city)
          ]
          | polars sort-by country
          | polars into-nu 
          | each {|row| $"\t# icloud Ip($row.family) entries for ($row.country)\n"  ++ "\t" ++ ( $row.range | str join ",\n\t") + "," }
        ) }
            add_description: {
                append "# source: icloud-relay"
            }
        }
    }

    export def "talos fetch icloud-relay" [] {
        let cache_dir = talos prepare cache "icloud-relay"
        let state_file = $cache_dir | path join "state.nuon"

        if ($state_file | path exists) {
            let state = open $state_file
            if $state.etag? != null {
                # check the freshness of the etag. if the etag not older than 5 days,
                # we can rely on it
                if $state.timestamp != null and (((date now) - ($state.timestamp | into datetime)) < 5day) {
                    let $most_recent = $cache_dir | path join (get_filename $state.etag)
                    if ($most_recent | path exists) {
                        # ignore the timestamp updating a different flow
                        return (polars open $most_recent --type arrow)
                    }
                }
            }
        }

        let meta = get_meta
        let cached_file = $cache_dir | path join $meta.cache_filename

        if ($cached_file | path exists) {
            # refresh the state data we have
            {
                etag: $meta.cache_key
                timestamp: (date now | format date)
            } | save -f $state_file
            let $cached = (polars open $cached_file --type arrow)
            log debug ([done opening file] | str join " ")
            return $cached
        }

        let tmp_dir = talos prepare tmp "icloud-relay"
        let tmp_file = $tmp_dir | path join $meta.tmp_filename

        if ($tmp_file | path exists) {
            rm $tmp_file
        }

        log debug ([fetching $URL] | str join " ")
        curl $URL -o $"( $tmp_file )"
        log debug ([fetched $URL] | str join " ")

        polars open $tmp_file --type csv --no-header --schema $meta.initial_schema
        | polars with-column (
            (
                polars when (polars col range | polars contains :) "v6"
                | polars otherwise "v4"
            )
            | polars as "family"
        )
        | polars sort-by $meta.sort_keys
        | polars save -t arrow $cached_file

        rm $tmp_file

        {
            etag: $meta.cache_key
            timestamp: (date now | format date)
        } | save -f $state_file

        return (polars open $cached_file --type arrow)
    }
}

export module dbip {
    def sources [] { ["asn-lite" "country-lite"] }

    def get_meta [type: string@sources, timestamp?: datetime] {
        let ts = $timestamp | default (date now) | format date "%Y-%m"

        match $type {
            "asn-lite" => {
                url: $"https://download.db-ip.com/free/dbip-asn-lite-($ts).csv.gz"
                tmp_filename: $"dbip-asn-lite-($ts).csv.gz"
                cache_filename: $"dbip-asn-lite-($ts).arrow"
                initial_schema: {
                    start: str
                    end: str
                    asn: u32
                    as_name: str
                }
                sort_keys: [asn family]
            }
            "country-lite" => {
                url: $"https://download.db-ip.com/free/dbip-country-lite-($ts).csv.gz"
                tmp_filename: $"dbip-country-lite-($ts).csv.gz"
                cache_filename: $"dbip-country-lite-($ts).arrow"
                initial_schema: {start: str, end: str, country: str}
                sort_keys: [country family]
            }
        }
    }

    def fetch [type: string@sources, timestamp?: datetime] {
        let timestamp = $timestamp | default (date now)

        let cache_dir = talos prepare cache "dbip"

        let meta = get_meta $type $timestamp
        let cached_file = $cache_dir | path join $meta.cache_filename

        if ($cached_file | path exists) {
            # don't think a schema is even required?
            return (polars open $cached_file --type arrow)
        }

        let tmp_dir = talos prepare tmp "dbip"
        let tmp_file = $tmp_dir | path join $meta.tmp_filename

        if ($tmp_file | path exists) {
            rm $tmp_file
        }

        log debug ([fetching $meta.url] | str join " ")
        curl $meta.url -o $"( $tmp_file )"
        log debug ([fetched $meta.url] | str join " ")

        log info ([decompressing $tmp_file] | str join " ")
        gunzip -d $tmp_file
        log info ([decompressed $tmp_file] | str join " ")

        let decompressed_file = $tmp_file | str replace --regex "\\.gz$" ""

        log debug ([processing data file for $type] | str join " ")
        polars open $decompressed_file --type csv --no-header --schema $meta.initial_schema
        | polars with-column (
            (
                polars when (polars col start | polars contains :) "v6"
                | polars otherwise "v4"
            )
            | polars as "family"
        )
        | polars sort-by $meta.sort_keys
        | polars save -t arrow $cached_file

        log debug (
            [
                done
                processing
                data
                file
                for
                $type
                cache
                written
                to
                $cached_file
            ]
            | str join " "
        )

        rm $decompressed_file

        return (polars open $cached_file --type arrow)
        # talos fetch dbip-country   | polars filter-with ( polars col country |  polars is-in  [ "MV" "TH" "MY" ] )  | polars group-by [ ( polars col country ) (polars col family) ] |  polars agg [  (polars col start) (polars col end) ]
    }

    export def serializer_asn [] {
        return {
            serialize: {|df| append (
          $df | polars group-by [
            (polars col asn)
            (polars col family) 
            (polars col as_name)
          ] 
          | polars agg [
            ( ( polars concat-str " - " [(polars col start) (polars col end)] )  | polars as "range")
          ]
          | polars sort-by asn
          | polars into-nu 
          | each {|row| 
            $"\t# dbip Ip($row.family) entries for ($row.as_name)\(($row.asn)\)\n"  ++ "\t" ++ ( ($row.range)  | str join ",\n\t") + "," }
        ) }
            add_description: {
                append "# source: dbip-asn-lite"
            }
        }
    }

    export def serializer_country [] {
        {
            serialize: {|df| append (
          $df | polars group-by [
            (polars col country)
            (polars col family) 
          ] 
          | polars agg [
            ( ( polars concat-str " - " [ (polars col start) (polars col end) ] )  | polars as "range" )
          ]
          | polars sort-by country
          | polars into-nu 
          | each {|row| $"\t# dbip Ip($row.family) entries for ($row.country)\n"  ++ "\t" ++ ( ($row.range)  | str join ",\n\t") + "," }
        ) }
            add_description: {
                append "# source: dbip-country-lite"
            }
        }
    }

    export def "talos fetch dbip-asn-index" [] {
        fetch asn-lite | polars select asn as_name | polars unique
    }

    export def "talos fetch dbip-asn-lite" [] {
        fetch asn-lite
    }

    export def "talos fetch dbip-country-lite" [] {
        fetch country-lite
    }
}

export def "talos df-debug" [] {
    let df = $in

    # TODO: try items here

    use std iter

    $df
    | columns
    | zip ($df | values | each { $in | get 0? })
    | each { $in | into record }
    | reduce --fold {} {|it, acc|
    $acc | insert ($it | get "0") ($it | get "1") 
  }
}

# talos fetch dbip-country   | polars filter-with ( polars col country |  polars is-in  [ "MV" "TH" "MY" ] )  | polars group-by [ ( polars col country ) (polars col family) ] |  polars agg [  (polars col start) (polars col end) ] | polars into-nu | less

export def "talos serialize" [ 
  source:string             # data source 
  table_family:string       # the nftables family
  table_name:string         # the nftables family name
  set_name:string           # the nftables set name
  type:string               # the nftables set type.
  --extra(-e):list = []     # extra entries to add
] {
    let type = match $type {
        "ipv4_addr" | "v4" | "ipv4" => "v4"
        "ipv6_addr" | "v6" | "ipv6" => "v6"
        _ => {
            return (error make {
      msg: "unknown set type"
      label: {
        text: "use a known set type such as 'ipv4_addr' or 'ipv6_addr'"
        span: (metadata $type).span
      }
    })
        }
    }
    let in_span = (metadata $in).span

    let pipeline = $in
    | polars filter ((polars col family) == $type)

    # checking for empty dataframes
    # TODO: use polars shape for counting
    if ($pipeline | polars select (polars col family | polars count) | polars into-nu | get family | get 0) == 0 {
        return (error make {
      msg: "empty data frame"
      label: {
        text: $"this dataframe does not contain any Ip($type) address"
        span: $in_span
      }
    })
    }

    let ser = match $source {
        "icloud-relay" => {
            use icloud-relay [serializer]
            serializer
        }
        "dbip-asn-lite" => {
            use dbip [serializer_asn]
            serializer_asn
        }
        "dbip-country-lite" => {
            use dbip [serializer_country]
            serializer_country
        }
        _ => {
            return (error make {
        msg: "invalid source"
        label: {
          text: $"unknown source"
          span: ( metadata $source).span
        }
      })
        }
    }

    let base = if ($extra | length) > 0 {
        []
        | append "# static entries "
        | append $"add element ($table_family) ($table_name) ($set_name) {"
        | append ($extra | each { "\t" + $in + ","  } | str join "\n")
        | append "}\n"
    } else {
        []
    }

    log debug ([started serializing for $source] | str join " ")
    # collecting everything to a string because nu does not buffer writes. while it is
    # kind of questionable to collect an arbitrary sized polars dataframe into
    # memory, it sure beats doing an arbitrary number of writes to a file
    $base
    | do $ser.add_description
    | append $"add element ($table_family) ($table_name) ($set_name) {"
    | do $ser.serialize $pipeline
    | append "}\n"
}
