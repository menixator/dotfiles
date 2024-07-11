{ lib, pkgs, config, self, ... }:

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
    email = config.hush.secondaryEmail;
    environmentFile = "${pkgs.writeText "acme-cloudflare-env" 
    ''
    CLOUDFLARE_DNS_API_TOKEN_FILE=${cloudflareTokenFile}
    ''}";
    webroot = null;
  };
  acmeEntry = lib.types.submodule {
    options = {
      publicized = lib.mkOption {
        type = lib.types.bool;
        description = "Whether the entry is publicized or not.";
      };

      fqdn = lib.mkOption {
        type = lib.types.string;
        description = "Fully Qualified Domain Name (FQDN) associated with the entry.";
      };
    };
  };
in
{

  options = {
    security.acme = {
      primaryEntries = lib.mkOption {
        default = [ ];
        type = lib.types.listOf acmeEntry;
        description = "Primary entries for ACME.";
      };

      secondaryEntries = lib.mkOption {
        default = [ ];
        type = lib.types.listOf acmeEntry;
        description = "Secondary entries for ACME.";
      };
    };
  };

  config =
    let
      cfg = config;
      acme = cfg.security.acme;
    in
    lib.mkIf (((builtins.length acme.primaryEntries) + (builtins.length acme.secondaryEntries)) > 0) {

      sops.secrets."acme/linode_token" = lib.mkIf ((builtins.length acme.primaryEntries) > 0) {
        format = "yaml";
        sopsFile = "${self}/secrets/acme.yaml";

        # only acme user / a user who belongs to acme group can read it
        owner = config.users.users.acme.name;
        group = config.users.users.acme.group;
      };

      sops.secrets."acme/cloudflare_token" = lib.mkIf ((builtins.length acme.secondaryEntries) > 0) {
        format = "yaml";
        sopsFile = "${self}/secrets/acme.yaml";

        # only acme user / a user who belongs to acme group can read it
        owner = config.users.users.acme.name;
        group = config.users.users.acme.group;
      };


      # allow nginx to access certs
      users.users."${config.services.nginx.user}".extraGroups = lib.mkIf cfg.services.nginx.enable [
        config.security.acme.defaults.group
      ];


      security.acme =
        let
          entriesToCertOptions = certOptions: entry: { name = entry.fqdn; value = certOptions; };
        in
        {
          acceptTerms = true;
          certs = builtins.listToAttrs
            (
              (map (entriesToCertOptions linodeCertOptions) acme.primaryEntries)
              ++
              (map (entriesToCertOptions cloudflareCertOptions) acme.secondaryEntries)
            );
        };
    };
}
