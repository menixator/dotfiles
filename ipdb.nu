# requires v0.91 for tee
# requires gunzip

module talos {
  export def "talos prepare cache" [additional:string] [] {
    let cache_dir = $env.TALOS_CACHE_PATH? | default "/tmp/talos/var/cache/talos"
    
    let full_path = $cache_dir | path join $additional

    if ( not ( $full_path | path exists ) ) {
      mkdir $full_path
    }
    return $full_path
  }
}

module db-ip { 
  
    # formats the timestamp in a manner that db-ip accepts
    def format_timestamp [ timestamp: datetime ] {
      $timestamp | format date "%Y-%m"
    }
    
    # returns a url to retrive the country_lite db from db-ip.com for a timestamp
    def country_lite_url [ timestamp: datetime ] {
      $"https://download.db-ip.com/free/dbip-country-lite-(format_timestamp $timestamp).csv.gz"
    }
    
    def country_lite_file_name [ timestamp: datetime ] {
      $"dbip-country-lite-(format_timestamp $timestamp).csv"
    }


    def asn_lite_url [ timestamp: datetime ] {
      $"https://download.db-ip.com/free/dbip-asn-lite-(format_timestamp $timestamp).csv.gz"
    }

    def asn_lite_file_name [ timestamp: datetime] {
      $"dbip-asn-lite-(format_timestamp $timestamp).csv"
    }

    def fetch [url:string, cache_name:string, headers:list ] {
      use talos "talos prepare cache"
      let cache_dir = talos prepare cache "db-ip"
      let cached_file = $cache_dir | path join $cache_name

      if ( $cached_file | path exists ) {
        return ( open --raw $cached_file | from csv --noheaders | rename ...$headers )
      }

      http get $url | gunzip -c | tee { save $cached_file } | from csv | rename ...$headers
    }

    def list_types [] {
      ["asn-lite" "country-lite"]
    }

    export def "talos fetch db-ip" [
      list_name:string@list_types
      --timestamp (-t): datetime 
    ] { 

      let timestamp = $timestamp | default (date now)

      match $list_name {
          "asn-lite" => {
            let $url = asn_lite_url $timestamp
            let $filename = asn_lite_file_name $timestamp
            fetch $url $filename [ "start" "end" "asn" "as_name" ]
          },
          "country-lite" => {
            let $url = country_lite_url $timestamp
            let $filename = country_lite_file_name $timestamp
            fetch $url $filename [ "start" "end" "country" ]
          }
      }

    }
}
