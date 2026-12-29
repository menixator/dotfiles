_: {
  flake.modules.nixos.nginx-cloudflare-realips =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.services.nginx.ext.mapCloudflareIps = lib.mkOption {
        type = lib.types.bool;
        description = "Whether to map cloudflare connecting ips to the real ips";
        default = false;
      };

      config =
        let
          cfg = config.services.nginx.ext;
        in
        {
          services.nginx.commonHttpConfig =
            let
              realIpsFromList = lib.strings.concatMapStringsSep "\n" (x: "set_real_ip_from  ${x};");
              fileToList = x: lib.strings.splitString "\n" (builtins.readFile x);
              v4 = fileToList (
                pkgs.fetchurl {
                  url = "https://www.cloudflare.com/ips-v4";
                  sha256 = "0ywy9sg7spafi3gm9q5wb59lbiq0swvf0q3iazl0maq1pj1nsb7h";
                }
              );
              v6 = fileToList (
                pkgs.fetchurl {
                  url = "https://www.cloudflare.com/ips-v6";
                  sha256 = "1ad09hijignj6zlqvdjxv7rjj8567z357zfavv201b9vx3ikk7cy";
                }
              );
            in
            lib.mkIf cfg.mapCloudflareIps
              #nginx
              ''
                # Cloudflare IPv4s. Fetched from:  https://www.cloudflare.com/ips-v4
                ${realIpsFromList v4}

                # Cloudflare IPv6s. Fetched from:  https://www.cloudflare.com/ips-v6
                ${realIpsFromList v6}
                real_ip_header CF-Connecting-IP;
              '';
        };
    };
}
