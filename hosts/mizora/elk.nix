{ self, config, ... }:
let
  kibanaEnv = config.sops.secrets."kibana.env".path;
  fromEnv = str: "\${${str}}";
  certificateLocation = config.security.acme.certs."elastic.${config.hush.primarySLD}".directory;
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

  # FIXME: use a new group for these
  users.users.elasticsearch.extraGroups = [
    config.security.acme.defaults.group
  ];

  networking.extraHosts = ''
    127.0.0.1 elastic.${config.hush.primarySLD} 
    127.0.0.1 kibana.${config.hush.primarySLD} 
  '';
  services.elasticsearch.enable = true;
  services.elasticsearch.entitlementPolicies = {
    x-pack-core = {
      "org.elasticsearch.sslconfig" = [
        {
          files = [
            {
              path = certificateLocation + "/chain.pem";
              mode = "read";
            }
            {
              path = certificateLocation + "/key.pem";
              mode = "read";
            }
            {
              path = certificateLocation + "/fullchain.pem";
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
              path = certificateLocation + "/chain.pem";
              mode = "read";
            }
            {
              path = certificateLocation + "/key.pem";
              mode = "read";
            }
            {
              path = certificateLocation + "/fullchain.pem";
              mode = "read";
            }
          ];
        }
      ];
    };
  };
  services.elasticsearch.config = {
    # enable ssl for http port
    xpack.security.http.ssl.enabled = true;
    xpack.security.http.ssl.certificate = "${certificateLocation}/fullchain.pem";
    xpack.security.http.ssl.key = "${certificateLocation}/key.pem";
    xpack.security.http.ssl.certificate_authorities = "${certificateLocation}/chain.pem";

    # enable ssl for transport port
    xpack.security.transport.ssl.enabled = true;
    xpack.security.transport.ssl.certificate = "${certificateLocation}/fullchain.pem";
    xpack.security.transport.ssl.key = "${certificateLocation}/key.pem";
    xpack.security.transport.ssl.certificate_authorities = "${certificateLocation}/chain.pem";
    xpack.security.transport.ssl.verification_mode = "certificate";
    # enable audit logging
    xpack.security.audit.enabled = true;
    xpack.security.autoconfiguration.enabled = false;
    path = {
      data = "/tmp/elastic";
      logs = "/var/lib/elasticsearch/logs";
    };

    http.port = 9200;
    transport.port = 9300;
  };

  sops.secrets."kibana.env" = {
    format = "dotenv";
    sopsFile = "${self}/secrets/mizora/kibana.env";
  };

  systemd.services.kibana.serviceConfig.EnvironmentFile = [ kibanaEnv ];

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
