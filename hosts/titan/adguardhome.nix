{
  lib,
  config,
  private,
  self,
  ...
}:
let
  fqdn = "adguard.${config.hush.primarySLD}";

  host = "127.0.0.1";
  port = 10000;
in
{
  imports = [ private.nixosModules.adguardhome ];

  security.acme.primaryEntries = [
    {
      inherit fqdn;
      publicized = false;
    }
  ];

  services.nginx.virtualHosts."${fqdn}" = {
    forceSSL = true;
    useACMEHost = fqdn;
    locations."/" = {
      proxyPass = "http://${host}:${toString port}";
    };
  };

  services.adguardhome = {
    inherit port;
    inherit host;

    enable = true;
    mutableSettings = true;

    settings = {
      auth_attempts = 5;
      block_auth_min = 15;
      clients = {
        persistent = [
          {
            blocked_services = {
              ids = [ ];
              schedule = {
                time_zone = "Local";
              };
            };
            filtering_enabled = false;
            ids = [
              # eth
              "90:2e:16:ef:0f:db"
              "192.168.100.11"
              # wifi
              "e0:0a:f6:35:3f:7d"
              "192.168.100.10"
              # hub
              "00:e0:4c:68:01:be"
              "192.168.100.12"
            ];
            ignore_querylog = false;
            ignore_statistics = false;
            name = "mizora";
            parental_enabled = false;
            safe_search = {
              bing = true;
              duckduckgo = true;
              ecosia = false;
              enabled = false;
              google = true;
              pixabay = true;
              yandex = true;
              youtube = true;
            };
            safebrowsing_enabled = false;
            tags = [ ];
            uid = "76d48ea7-e851-476c-ba32-1afdb60176de";
            upstreams = [ ];
            upstreams_cache_enabled = false;
            upstreams_cache_size = 0;
            use_global_blocked_services = false;
            use_global_settings = true;
          }
          {
            blocked_services = {
              ids = [
                "youtube"
              ];
              schedule = {
                time_zone = "Local";
              };
            };
            filtering_enabled = false;
            ids = [
              "38:ca:73:bd:41:1a"
              "fc:d5:d9:ba:12:4a"
            ];
            ignore_querylog = false;
            ignore_statistics = false;
            name = "dhiraagu-tv";
            parental_enabled = false;
            safe_search = {
              bing = true;
              duckduckgo = true;
              ecosia = false;
              enabled = false;
              google = true;
              pixabay = true;
              yandex = true;
              youtube = true;
            };
            safebrowsing_enabled = false;
            tags = [ ];
            uid = "01955bcf-8551-7efb-9cd7-d50afae6265c";
            upstreams = [ ];
            upstreams_cache_enabled = false;
            upstreams_cache_size = 0;
            use_global_blocked_services = false;
            use_global_settings = true;
          }
        ];
        runtime_sources = {
          arp = true;
          dhcp = true;
          hosts = true;
          rdns = false;
          whois = true;
        };
      };
      dhcp = {
        dhcpv4 = {
          gateway_ip = "192.168.100.2";
          icmp_timeout_msec = 1000;
          lease_duration = 86400;
          options = [

            # https://jjjordan.github.io/dhcp119/
            # dns search suffix
            "119 hex 0766696E6F6C687500"
          ];
          range_end = "192.168.100.254";
          range_start = "192.168.100.100";
          subnet_mask = "255.255.255.0";
        };
        dhcpv6 = {
          lease_duration = 86400;
          ra_allow_slaac = false;
          ra_slaac_only = false;
          range_start = "";
        };
        enabled = true;
        interface_name = "eth0";
        local_domain_name = "finolhu";
      };
      dns = {
        aaaa_disabled = true;
        allowed_clients = [ ];
        anonymize_client_ip = false;
        bind_hosts = [
          "192.168.100.2"
        ];
        blocked_hosts = [
          "version.bind"
          "id.server"
          "hostname.bind"
        ];
        bogus_nxdomain = [ ];
        bootstrap_dns = [
          "192.168.100.1"
        ];
        bootstrap_prefer_ipv6 = false;
        cache_optimistic = false;
        cache_size = 4194304;
        cache_ttl_max = 0;
        cache_ttl_min = 0;
        disallowed_clients = [ ];
        dns64_prefixes = [ ];
        edns_client_subnet = {
          custom_ip = "";
          enabled = false;
          use_custom = false;
        };
        enable_dnssec = false;
        fallback_dns = [ ];
        fastest_timeout = "1s";
        handle_ddr = true;
        hostsfile_enabled = true;
        ipset = [ ];
        ipset_file = "";
        local_ptr_upstreams = [
          "192.168.100.2"
        ];
        max_goroutines = 300;
        port = 53;
        private_networks = [ ];
        ratelimit = 20;
        ratelimit_subnet_len_ipv4 = 24;
        ratelimit_subnet_len_ipv6 = 56;
        ratelimit_whitelist = [ ];
        refuse_any = true;
        serve_http3 = false;
        serve_plain_dns = true;
        trusted_proxies = [
          "127.0.0.0/8"
          "::1/128"
        ];
        upstream_dns = [
          "https://cloudflare-dns.com/dns-query"
          "[/myip.opendns.com/] resolver1.opendns.com resolver2.opendns.com resolver3.opendns.com resolver4.opendns.com"
        ];
        upstream_dns_file = "";
        upstream_mode = "load_balance";
        upstream_timeout = "10s";
        use_dns64 = false;
        use_http3_upstreams = false;
        use_private_ptr_resolvers = true;
      };
      filtering = {
        blocked_response_ttl = 10;
        blocked_services = {
          ids = [ ];
          schedule = {
            time_zone = "Local";
          };
        };
        blocking_ipv4 = "";
        blocking_ipv6 = "";
        blocking_mode = "default";
        cache_time = 30;
        filtering_enabled = true;
        filters_update_interval = 24;
        parental_block_host = "family-block.dns.adguard.com";
        parental_cache_size = 1048576;
        parental_enabled = false;
        protection_disabled_until = null;
        protection_enabled = true;
        rewrites =
          [
            {
              answer = "192.168.100.2";
              domain = "titan.finolhu";
            }
            {
              answer = "192.168.100.4";
              domain = "cache.nix";
            }
            {
              answer = "192.168.100.4";
              domain = "cache.nix.finolhu";
            }
            {
              answer = "myip.opendns.com";
              domain = "ip";
            }
          ]
          ++ (
            # assume all the non public dns entries that titan has have to be added as
            # static dns entries
            lib.pipe config.security.acme.primaryEntries [
              # only the non-publicized entries
              (builtins.filter (entry: !entry.publicized))
              (map (entry: {
                domain = entry.fqdn;
                answer = "192.168.100.2";
              }))
            ]
          )
          ++ (
            let
              apolloAcme = self.nixosConfigurations.apollo.config.security.acme;
            in
            # assume all the non public dns entries that apollo has have to be added as
            # static dns entries
            lib.pipe apolloAcme.secondaryEntries [
              # only the non-publicized entries
              (builtins.filter (entry: !entry.publicized))
              (map (entry: [ entry.fqdn ] ++ apolloAcme.certs."${entry.fqdn}".extraDomainNames))
              lib.flatten
              (map (fqdn: {
                domain = fqdn;
                answer = "10.42.42.1";
              }))
            ]
          );
        safe_fs_patterns = [
          "/var/lib/private/AdGuardHome/data/userfilters/*"
        ];
        safe_search = {
          bing = true;
          duckduckgo = true;
          ecosia = true;
          enabled = false;
          google = true;
          pixabay = true;
          yandex = true;
          youtube = true;
        };
        safebrowsing_block_host = "standard-block.dns.adguard.com";
        safebrowsing_cache_size = 1048576;
        safebrowsing_enabled = false;
        safesearch_cache_size = 1048576;
      };
      filters = [
        {
          enabled = false;
          id = 1;
          name = "AdGuard DNS filter";
          url = "https://adguardteam.github.io/AdGuardSDNSFilter/Filters/filter.txt";
        }
        {
          enabled = true;
          id = 2;
          name = "AdAway Default Blocklist";
          url = "https://adaway.org/hosts.txt";
        }
        {
          enabled = true;
          id = 1664981276;
          name = "Dan Pollock's List";
          url = "https://someonewhocares.org/hosts/zero/hosts";
        }
        {
          enabled = true;
          id = 1664981277;
          name = "Game Console Adblock List";
          url = "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/GameConsoleAdblockList.txt";
        }
        {
          enabled = true;
          id = 1664981278;
          name = "OISD Blocklist Basic";
          url = "https://abp.oisd.nl/basic/";
        }
        {
          enabled = true;
          id = 1664981279;
          name = "Perflyst and Dandelion Sprout's Smart-TV Blocklist";
          url = "https://raw.githubusercontent.com/Perflyst/PiHoleBlocklist/master/SmartTV-AGH.txt";
        }
        {
          enabled = true;
          id = 1664981280;
          name = "NoCoin Filter List";
          url = "https://raw.githubusercontent.com/hoshsadiq/adblock-nocoin-list/master/hosts.txt";
        }
        {
          enabled = true;
          id = 1664981281;
          name = "Peter Lowe's List";
          url = "https://pgl.yoyo.org/adservers/serverlist.php?hostformat=adblockplus&showintro=1&mimetype=plaintext";
        }
        {
          enabled = true;
          id = 1664981282;
          name = "Dandelion Sprout's Anti-Malware List";
          url = "https://raw.githubusercontent.com/DandelionSprout/adfilt/master/Alternate%20versions%20Anti-Malware%20List/AntiMalwareAdGuardHome.txt";
        }
        {
          enabled = true;
          id = 1664981283;
          name = "Scam Blocklist by DurableNapkin";
          url = "https://raw.githubusercontent.com/durablenapkin/scamblocklist/master/adguard.txt";
        }
        {
          enabled = true;
          id = 1664981284;
          name = "The Big List of Hacked Malware Web Sites";
          url = "https://raw.githubusercontent.com/mitchellkrogza/The-Big-List-of-Hacked-Malware-Web-Sites/master/hosts";
        }
        {
          enabled = true;
          id = 1664981285;
          name = "Online Malicious URL Blocklist";
          url = "https://malware-filter.gitlab.io/malware-filter/urlhaus-filter-agh-online.txt";
        }
        {
          enabled = true;
          id = 1664981287;
          name = "WindowsSpyBlocker - Hosts spy rules";
          url = "https://raw.githubusercontent.com/crazy-max/WindowsSpyBlocker/master/data/hosts/spy.txt";
        }
        {
          enabled = true;
          id = 1664981289;
          name = "PiHole Block List";
          url = "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts";
        }
      ];
      http = {
        pprof = {
          enabled = false;
          port = 6060;
        };
        session_ttl = "720h";
      };
      http_proxy = "";
      language = "";
      log = {
        compress = false;
        enabled = true;
        file = "";
        local_time = false;
        max_age = 3;
        max_backups = 0;
        max_size = 100;
        verbose = true;
      };
      os = {
        group = "";
        rlimit_nofile = 0;
        user = "";
      };
      querylog = {
        dir_path = "";
        enabled = true;
        file_enabled = true;
        ignored = [ ];
        interval = "2160h";
        size_memory = 1000;
      };
      schema_version = 29;
      statistics = {
        dir_path = "";
        enabled = true;
        ignored = [ ];
        interval = "168h";
      };
      theme = "dark";
      tls = {
        allow_unencrypted_doh = false;
        certificate_chain = "";
        certificate_path = "";
        dnscrypt_config_file = "";
        enabled = false;
        force_https = false;
        port_dns_over_quic = 853;
        port_dns_over_tls = 853;
        port_dnscrypt = 0;
        port_https = 443;
        private_key = "";
        private_key_path = "";
        server_name = "";
        strict_sni_check = false;
      };
      user_rules = [
        ''
          ||mizora.finolhu^$dnsrewrite=NOERROR;A;192.168.100.10
          ||mizora.finolhu^$dnsrewrite=NOERROR;A;192.168.100.11
          ||mizora.finolhu^$dnsrewrite=NOERROR;A;192.168.100.12
        ''

      ];
      whitelist_filters = [ ];
    };
  };

}
