{ pkgs, config, ... }: {

  sops.secrets."acme/linode_token" = {
    format = "yaml";
    sopsFile = ../../secrets/acme.yaml;

    # only acme user / a user who belongs to acme group can read it
    owner = config.users.users.acme.name;
    group = config.users.users.acme.group;
  };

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
      linodeTokenFile = config.sops.secrets."acme/linode_token".path;
      cloudflareTokenFile = config.sops.secrets."acme/cloudflare_token".path;

      linodeCertOptions =
        {
          dnsProvider = "linode";
          email = config.hush.primaryEmail;
          environmentFile = "${pkgs.writeText "acme-linode-env" 
    ''
      LINODE_TOKEN_FILE=${linodeTokenFile}
    ''}";
          webroot = null;
        };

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
          "firefly.example.org" = linodeCertOptions;
          "adguard.example.org" = linodeCertOptions;
          "vault.example.org" = linodeCertOptions;
        };
    };
}
