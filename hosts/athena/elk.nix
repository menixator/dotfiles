{ pkgs, import', lib, ... }: {
  imports = [
    (import' /overlays/elk.nix)
    (import' /modules/elasticsearch.nix)
    (import' /modules/kibana.nix)
  ];


  services.elasticsearch.enable = true;
  services.elasticsearch.extraConf = ''
    # to enable enrollments
    xpack.security.enrollment.enabled: true

    #  org.elasticsearch.ElasticsearchSecurityException: invalid SSL configuration for xpack.security.transport.ssl - server ssl configuration requires a key and certificate, but these have not been configured; you must set either [xpack.security.transport.ssl.keystore.path], or both [xpack.security.transport.ssl.key] and [xpack.security.transport.ssl.certificate]

    xpack.security.transport.ssl.enabled: true
    xpack.security.transport.ssl.keystore.path: /var/lib/elasticsearch/config/certs/transport.p12
    xpack.security.transport.ssl.keystore.type: PKCS12

    xpack.security.http.ssl.enabled: true
    xpack.security.http.ssl.keystore.path: /var/lib/elasticsearch/config/certs/http.p12
    xpack.security.http.ssl.keystore.type: PKCS12

  '';
  # its very annoying to debug issues if elasticsearch doesnt come up but the curl script keeps running on a loop
  systemd.services.elasticsearch.serviceConfig.ExecStartPost = lib.mkOverride 99 [ ];
  services.kibana.enable = true;

  services.kibana.elasticsearch.hosts = [ "https://127.0.0.1:9200" ];
  services.kibana.elasticsearch.username = "kibana_system";
  services.kibana.elasticsearch.password = "ENBui+5zXOAZ6yP+7Zwh";
  services.kibana.elasticsearch.certificateAuthorities = [ "/var/lib/kibana/http_ca.crt" ];

}
