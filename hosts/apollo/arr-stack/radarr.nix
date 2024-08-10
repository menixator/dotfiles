{
  config,
  pkgs,
  self,
  ...
}:
let
  fqdn = "radarr.${config.hush.secondarySLD}";
  host = "127.0.0.1";
  # cant be changed through the module
  port = 7878;
  addr = "${host}:${toString port}";

  dataDir = "/mnt/data/config";
in
{
  # radarr is not public
  security.acme.secondaryEntries = [
    {
      inherit fqdn;
      publicized = false;
    }
  ];
  services.radarr = {
    enable = true;
    group = "media";
    dataDir = "${dataDir}/radarr";
    package = pkgs.callPackage (import "${self}/pkgs/radarr.nix") { };
  };
  services.nginx.virtualHosts."${fqdn}" = {
    listenAddresses = [ "10.42.42.1" ];

    forceSSL = true;
    useACMEHost = fqdn;

    locations."/" = {
      proxyPass = "http://${addr}";

      extraConfig = ''
        proxy_set_header Accept-Encoding "";
        sub_filter
        '</head>'
        '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/radarr/radarr-base.css">
        <link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/addons/radarr/radarr-darker/radarr-darker.css">
        </head>';
        sub_filter_once on;
      '';
    };
  };
}
