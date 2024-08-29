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
      beta_bind_port = 4000;
      bind_host = "0.0.0.0";
      bind_port = 3000;
      block_auth_min = 15;
      clients = {
        persistent = [
          {
            name = "dhiraagu-tv";
            tags = [ ];
            ids = [
              "fc:d5:d9:ba:12:4a"
              "38:ca:73:bd:41:1a"
            ];
            blocked_services = [ "youtube" ];
            upstreams = [ ];
            use_global_settings = true;
            filtering_enabled = false;
            parental_enabled = false;
            safesearch_enabled = false;
            safebrowsing_enabled = false;
            use_global_blocked_services = false;
          }
          {
            name = "artemis";
            tags = [ ];
            ids = [ "00:15:5d:64:e1:01" ];
            blocked_services = [ ];
            upstreams = [ ];
            use_global_settings = true;
            filtering_enabled = false;
            parental_enabled = false;
            safesearch_enabled = false;
            safebrowsing_enabled = false;
            use_global_blocked_services = false;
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
      debug_pprof = false;
      dhcp = {
        dhcpv4 = {
          gateway_ip = "192.168.100.2";
          icmp_timeout_msec = 1000;
          lease_duration = 86400;
          # https://jjjordan.github.io/dhcp119/
          options = [
            # TODO: change this to a plaintext value. I think adguardhome
            # supports it now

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
        # no screaming in my house.
        # this drops AAAA requests. AKA ipv6 dns requests
        aaaa_disabled = true;
        all_servers = false;
        allowed_clients = [ ];
        anonymize_client_ip = false;
        bind_hosts = [ "192.168.100.2" ];
        blocked_hosts = [
          "version.bind"
          "id.server"
          "hostname.bind"
        ];
        blocked_response_ttl = 10;
        blocked_services = [ ];
        blocking_ipv4 = "";
        blocking_ipv6 = "";
        blocking_mode = "default";
        bogus_nxdomain = [ ];
        bootstrap_dns = [ "192.168.100.1" ];
        cache_optimistic = false;
        cache_size = 4194304;
        cache_time = 30;
        cache_ttl_max = 0;
        cache_ttl_min = 0;
        disallowed_clients = [ ];
        edns_client_subnet = false;
        enable_dnssec = false;
        fastest_addr = false;
        fastest_timeout = "1s";
        filtering_enabled = true;
        filters_update_interval = 24;
        handle_ddr = true;
        ipset = [ ];
        local_ptr_upstreams = [ "192.168.100.2" ];
        max_goroutines = 300;
        parental_block_host = "family-block.dns.adguard.com";
        parental_cache_size = 1048576;
        parental_enabled = false;
        port = 53;
        private_networks = [ ];
        protection_enabled = true;
        querylog_enabled = true;
        querylog_file_enabled = true;
        querylog_interval = "2160h";
        querylog_size_memory = 1000;
        ratelimit = 20;
        ratelimit_whitelist = [ ];
        refuse_any = true;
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
        safebrowsing_block_host = "standard-block.dns.adguard.com";
        safebrowsing_cache_size = 1048576;
        safebrowsing_enabled = false;
        safesearch_cache_size = 1048576;
        safesearch_enabled = false;
        statistics_interval = 7;
        trusted_proxies = [
          "127.0.0.0/8"
          "::1/128"
        ];
        upstream_dns = [
          # DoH only
          "https://cloudflare-dns.com/dns-query"
          "[/myip.opendns.com/] resolver1.opendns.com resolver2.opendns.com resolver3.opendns.com resolver4.opendns.com"
        ];
        upstream_dns_file = "";
        upstream_timeout = "10s";
        resolve_clients = true;
        use_private_ptr_resolvers = true;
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
      http_proxy = "";
      language = "";
      log_compress = false;
      log_file = "";
      log_localtime = false;
      log_max_age = 3;
      log_max_backups = 0;
      log_max_size = 100;
      os = {
        group = "";
        rlimit_nofile = 0;
        user = "";
      };

      schema_version = 15;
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
      user_rules = [ ];
      verbose = true;
      web_session_ttl = 720;
      whitelist_filters = [ ];
    };
  };
}
