{
  flake.aspects.nixos.apollo.fail2ban =
    { config, pkgs, ... }:
    {
      # to test:
      # sudo fail2ban-client set "jellyfin-incorrect-password" banip "192.0.2.123"
      services.fail2ban = {
        enable = true;
        # Ban IP after 5 failures
        maxretry = 5;
        packageFirewall = pkgs.nftables;
        ignoreIP = [
          # Whitelist some subnets
          "10.0.0.0/8"
          "172.16.0.0/12"
          "192.168.0.0/16"
          "8.8.8.8" # whitelist a specific IP
          config.hush.badalchemy.ip
        ];
        bantime = "24h"; # Ban IPs for one day on the first ban
        bantime-increment = {
          enable = true; # Enable increment of bantime after each violation
          formula = "ban.Time * math.exp(float(ban.Count+1)*banFactor)/math.exp(1*banFactor)";
          maxtime = "168h"; # Do not ban for more than 1 week
          overalljails = true; # Calculate the bantime based on all the violations
        };
        jails = {
          sshd.settings.enabled = false;
          jellyfin-incorrect-password.settings = {
            backend = "auto";
            enabled = "true";
            port = 443;
            protocol = "tcp";
            filter = "jellyfin";
            maxretry = 3;
            # 27 hours
            bantime = 27 * 60 * 60;
            findtime = 3 * 60;
            logpath = "/var/lib/jellyfin/log/log_*.log";
            action = ''
              nftables[port=443]
            '';
          };
        };
      };

      environment.etc = {
        # Defines a filter that detects URL probing by reading the Nginx access log
        "fail2ban/filter.d/nginx-url-probe.conf".text = pkgs.lib.mkDefault (
          pkgs.lib.mkAfter ''
            [Definition]
            failregex = ^<HOST>.*(GET /(wp-|admin|boaform|phpmyadmin|\.env|\.git)|\.(dll|so|cfm|asp)|(\?|&)(=PHPB8B5F2A0-3C92-11d3-A3A9-4C7B08C10000|=PHPE9568F36-D428-11d2-A769-00AA001ACF42|=PHPE9568F35-D428-11d2-A769-00AA001ACF42|=PHPE9568F34-D428-11d2-A769-00AA001ACF42)|\\x[0-9a-zA-Z]{2})
          ''
        );

        # Detect failed jellyfin logins
        "fail2ban/filter.d/jellyfin.conf".text = pkgs.lib.mkDefault (
          pkgs.lib.mkAfter ''
            [Definition]
            failregex = ^.*Authentication request for "<F-USER>[^"]+</F-USER>" has been denied \(IP: "<ADDR>"\)\.
          ''
        );
      };
    };
}
