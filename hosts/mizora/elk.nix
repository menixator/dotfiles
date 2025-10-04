{ self, config, ... }:
let
  kibanaEnv = config.sops.secrets."kibana.env".path;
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
    "xpack.security.autoconfiguration.enabled" = false;
    path = {
      data = "/tmp/elastic";
      logs = "/var/lib/elasticsearch/logs";
    };
  };

  sops.secrets."kibana.env" = {
    format = "dotenv";
    sopsFile = "${self}/secrets/mizora/kibana.env";
  };

  systemd.services.kibana.serviceConfig.EnvironmentFile = [ kibanaEnv ];

  services.kibana = {
    enable = true;
    elasticsearch = {
      hosts = [ "http://127.0.0.1:9200" ];
      username = "\${KBN_ELASTIC_USERNAME}";
      password = "\${KBN_ELASTIC_PASSWORD}";
      #certificateAuthorities = [ "/var/lib/kibana/http_ca.crt" ];
    };
    extraConf = {
      "xpack.encryptedSavedObjects.encryptionKey" = "\${KBN_XPACK_ENCRYPTED_SAVED_OBJECTS_KEY}";
      "xpack.reporting.encryptionKey" = "\${KBN_XPACK_REPORTING_KEY}";
      "xpack.security.encryptionKey" = "\${KBN_SECURITY_KEY}";
    };
  };
}
