{ self, config, ... }:
let
  kibanaEnv = config.sops.secrets."kibana.env".path;
  passwordsFile = config.sops.secrets."elk.yaml".path;
  fromEnv = str: "\${${str}}";
in
{
  imports = [
    "${self}/modules/elasticsearch"
    "${self}/modules/kibana.nix"
    ./vector.nix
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
    };
    config = {
      # enable audit logging
      xpack.security.audit.enabled = true;

      # prevent elastic from autoconfiguring shit
      xpack.security.autoconfiguration.enabled = false;

      http.publish_host = "elastic.${config.hush.primarySLD}";
      http.port = 9200;
      transport.port = 9300;
    };

    auth.enabledReservedUsers = [
      "elastic"
    ];

    auth.passwordsFile = passwordsFile;

    auth.users.menixator.properties = {
      email = config.hush.primaryEmail;
      enabled = true;
      full_name = null;
      metadata = {
      };
      roles = [ "superuser" ];
      password = "hello_world";
    };

    auth.roles.hello = {
      properties = {
        applications = [
          {
            application = "kibana-.kibana";
            privileges = [ "all" ];
            resources = [ "*" ];
          }
        ];
        cluster = [ ];
        description = "Grants full access to all features in Kibana (including Solutions) and read-only access to data indices.";
        indices = [
          {
            allow_restricted_indices = false;
            names = [ "/~(([.]|ilm-history-).*)/" ];
            privileges = [
              "read"
              "view_index_metadata"
            ];
          }
          {
            allow_restricted_indices = false;
            names = [ "observability-annotations" ];
            privileges = [
              "read"
              "view_index_metadata"
              "write"
            ];
          }
          {
            allow_restricted_indices = false;
            names = [ ".slo-observability.*" ];
            privileges = [
              "read"
              "view_index_metadata"
              "write"
              "manage"
            ];
          }
          {
            allow_restricted_indices = false;
            names = [
              ".siem-signals*"
              ".lists-*"
              ".items-*"
              ".reindexed-v8-siem-signals*"
              ".reindexed-v8-lists-*"
              ".reindexed-v8-items-*"
            ];
            privileges = [
              "read"
              "view_index_metadata"
              "write"
              "maintenance"
            ];
          }
          {
            allow_restricted_indices = false;
            names = [
              ".internal.alerts*"
              ".reindexed-v8-internal.alerts*"
              ".alerts*"
              ".internal.preview.alerts*"
              ".reindexed-v8-internal.preview.alerts*"
              ".preview.alerts*"
              ".internal.adhoc.alerts*"
              ".adhoc.alerts*"
            ];
            privileges = [
              "read"
              "view_index_metadata"
              "write"
              "maintenance"
            ];
          }
          {
            allow_restricted_indices = false;
            names = [
              "profiling-*"
              ".profiling-*"
            ];
            privileges = [
              "read"
              "view_index_metadata"
            ];
          }
        ];
        metadata = {
        };
        run_as = [ ];
        transient_metadata = {
          enabled = true;
        };
      };
    };

    acme = {

      http = {
        enable = true;
        name = "elastic.${config.hush.primarySLD}";
      };

      transport = {
        enable = true;
        name = "elastic.${config.hush.primarySLD}";
      };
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

    waitForElasticsearch = true;
    acme.enable = true;
    acme.name = "kibana.${config.hush.primarySLD}";

    config = {
      elasticsearch = {
        hosts = [ "https://elastic.${config.hush.primarySLD}:9200" ];
        username = fromEnv "KBN_ELASTIC_USERNAME";
        password = fromEnv "KBN_ELASTIC_PASSWORD";
        #certificateAuthorities = [ "/var/lib/kibana/http_ca.crt" ];

        # ssl.certificate = cfg.elasticsearch.cert;
        # ssl.key = cfg.elasticsearch.key;
        # ssl.certificateAuthorities = cfg.elasticsearch.certificateAuthorities;
      };

      server.publicBaseUrl = "https://kibana.${config.hush.primarySLD}";
      server.host = "127.0.0.1";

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
