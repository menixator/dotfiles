{ config, pkgs, lib, ... }: {
  # start nginx after wireguard
  systemd.services.nginx.after = [ "wireguard-wg-admin.service" ];

  services.nginx = {
    enable = true;
    # Command used to generate: openssl dhparam -out dhparam.pem 2048
    #sslDhparam = "/etc/nginx/dhparam.pem";
    clientMaxBodySize = "20m";
    commonHttpConfig =
      let
        realIpsFromList =
          lib.strings.concatMapStringsSep "\n" (x: "set_real_ip_from  ${x};");
        fileToList = x: lib.strings.splitString "\n" (builtins.readFile x);
        cfipv4 = fileToList (pkgs.fetchurl {
          url = "https://www.cloudflare.com/ips-v4";
          sha256 = "0ywy9sg7spafi3gm9q5wb59lbiq0swvf0q3iazl0maq1pj1nsb7h";
        });
        cfipv6 = fileToList (pkgs.fetchurl {
          url = "https://www.cloudflare.com/ips-v6";
          sha256 = "1ad09hijignj6zlqvdjxv7rjj8567z357zfavv201b9vx3ikk7cy";
        });
      in
      ''
          ${realIpsFromList cfipv4}
          ${realIpsFromList cfipv6}
          real_ip_header CF-Connecting-IP;

        # refuse to serve
        server {
          listen ${ config.hush.apollo.ip }:443  ssl;
          listen 10.42.42.1:443 ssl;
          ssl_certificate /etc/ssl/certs/null.crt;
          ssl_certificate_key /etc/ssl/certs/null.key;
          server_name ${ config.hush.apollo.ip } "" _;
          ssl_reject_handshake on;
          return 444;
        }
      '';
  };
}


