{ self, config, ... }:
let
  kibanaEnv = config.sops.secrets."kibana.env".path;
  fromEnv = str: "\${${str}}";
  elasticCertLocation = config.security.acme.certs."elastic.${config.hush.primarySLD}".directory;
  kibanaCertLocation = config.security.acme.certs."kibana.${config.hush.primarySLD}".directory;
in
{
  imports = [
    "${self}/modules/elasticsearch.nix"
    "${self}/modules/kibana.nix"
  ];

  security.acme.defaults.dnsResolver = "1.1.1.1:53";

  security.acme.primaryEntries = [
    {
      fqdn = "elastic.${config.hush.primarySLD}";
      publicized = true;
    }
    {
      fqdn = "kibana.${config.hush.primarySLD}";
      publicized = true;
    }
  ];

  sops.secrets."elk.yaml" = {
    format = "binary";
    sopsFile = "${self}/secrets/mizora/elk.yaml";
  };

  # Create a separate group for the certificates
  users.users.elasticsearch.extraGroups = [
    "acme-elastic"
  ];
  # TODO: split these out
  users.users.acme.extraGroups = [
    "acme-elastic"
    "acme-kibana"
  ];
  security.acme.certs."elastic.${config.hush.primarySLD}".group = "acme-elastic";

  users.groups.acme-elastic = { };

  networking.extraHosts = ''
    127.0.0.1 elastic.${config.hush.primarySLD} 
    127.0.0.1 kibana.${config.hush.primarySLD} 
  '';
  services.elasticsearch = {
    enable = true;
    entitlementPolicies = {
      x-pack-core = {
        "org.elasticsearch.sslconfig" = [
          {
            files = [
              {
                path = elasticCertLocation;
                mode = "read";
              }
            ];
          }
        ];
      };

      server = {
        "org.elasticsearch.server" = [
          {
            files = [
              {
                path = elasticCertLocation;
                mode = "read";
              }
            ];
          }
        ];
      };
    };
    config = {

      # enable ssl for http port
      xpack.security.http.ssl = {
        enabled = true;
        certificate = "${elasticCertLocation}/fullchain.pem";
        key = "${elasticCertLocation}/key.pem";
        certificate_authorities = "${elasticCertLocation}/chain.pem";
      };

      # enable ssl for transport port
      xpack.security.transport.ssl = {
        enabled = true;
        certificate = "${elasticCertLocation}/fullchain.pem";
        key = "${elasticCertLocation}/key.pem";
        certificate_authorities = "${elasticCertLocation}/chain.pem";
        verification_mode = "certificate";
      };

      # enable audit logging
      xpack.security.audit.enabled = true;

      # prevent elastic from autoconfiguring shit
      xpack.security.autoconfiguration.enabled = false;

      path = {
        data = "/tmp/elastic";
        logs = "/var/lib/elasticsearch/logs";
      };

      http.port = 9200;
      transport.port = 9300;
    };
  };

  sops.secrets."kibana.env" = {
    format = "dotenv";
    sopsFile = "${self}/secrets/mizora/kibana.env";
  };

  systemd.services.kibana.serviceConfig.EnvironmentFile = [ kibanaEnv ];

  # Create a separate group for the certificates
  users.users.kibana.extraGroups = [
    "acme-kibana"
  ];
  security.acme.certs."kibana.${config.hush.primarySLD}".group = "acme-kibana";

  users.groups.acme-kibana = { };

  services.kibana = {
    enable = true;
    elasticsearch = {
      local = true;
      hosts = [ "https://elastic.${config.hush.primarySLD}:9200" ];
      username = fromEnv "KBN_ELASTIC_USERNAME";
      password = fromEnv "KBN_ELASTIC_PASSWORD";
      #certificateAuthorities = [ "/var/lib/kibana/http_ca.crt" ];
    };
    extraConf = {
      server.host = "127.0.0.1";
      server.ssl = {
        enabled = true;
        certificate = "${kibanaCertLocation}/fullchain.pem";
        key = "${kibanaCertLocation}/key.pem";
      };

      xpack.encryptedSavedObjects.encryptionKey = fromEnv "KBN_XPACK_ENCRYPTED_SAVED_OBJECTS_KEY";
      xpack.reporting.encryptionKey = fromEnv "KBN_XPACK_REPORTING_KEY";
      xpack.security.encryptionKey = fromEnv "KBN_SECURITY_KEY";

      # Disable telemetry.
      telemetry.optIn = false;
      telemetry.allowChangingOptInStatus = false;
      xpack.apm.telemetryCollectionEnabled = false;
    };
  };
}
