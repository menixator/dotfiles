{ pkgs, config, ... }: {

  sops.secrets."acme/cloudflare_token" = {
    format = "yaml";
    sopsFile = ../../secrets/acme.yaml;

    # only acme user / a user who belongs to acme group can read it
    owner = config.users.users.acme.name;
    group = config.users.users.acme.group;
  };

  # allow nginx to access certs
  users.users."${config.services.nginx.user}".extraGroups = [
    config.security.acme.defaults.group
  ];


  security.acme =
    let
      cloudflareTokenFile = config.sops.secrets."acme/cloudflare_token".path;
      cloudflareCertOptions = {
        dnsProvider = "cloudflare";
        email = "acme@example.org";
        environmentFile = "${pkgs.writeText "acme-cloudflare-env" 
    ''
      CLOUDFLARE_DNS_API_TOKEN_FILE=${cloudflareTokenFile}
    ''}";
        webroot = null;
      };

    in

    {
      acceptTerms = true;
      certs =
        {
          "jellyfin.example.com" = cloudflareCertOptions;
          "request.example.com" = cloudflareCertOptions;
          "accounts.example.com" = cloudflareCertOptions;
        };
    };
}
