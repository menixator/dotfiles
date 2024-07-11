{ pkgs, config, self, ... }: {

  sops.secrets."acme/linode_token" = {
    format = "yaml";
    sopsFile = "${self}/secrets/acme.yaml";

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
