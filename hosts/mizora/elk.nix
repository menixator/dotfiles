{ self, config, ... }:
let
  kibanaEnv = config.sops.secrets."kibana.env".path;
  fromEnv = str: "\${${str}}";
in
{
  imports = [
    "${self}/modules/elasticsearch.nix"
    "${self}/modules/kibana.nix"
  ];

  sops.secrets."elk.yaml" = {
    format = "binary";
    sopsFile = "${self}/secrets/mizora/elk.yaml";
  };

  services.elasticsearch.enable = true;
  services.elasticsearch.config = {
    #xpack.security.http.ssl.enabled = true;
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
      hosts = [ "http://127.0.0.1:9200" ];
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
