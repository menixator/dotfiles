{ pkgs, inputs, config, ... }:

let
  dataDir = "/mnt/data/config";
  sld = config.hush.secondarySLD;
in
{
  #open nginx port on wireguard interface
  networking.firewall.preRefuseRules = ''
    # TODO remove me
    iifname "wg-admin" tcp dport 80 counter accept
    iifname "wg-admin" tcp dport 443 counter accept
  '';

  services.sonarr = {
    enable = true;
    group = "media";
    dataDir = "${dataDir}/sonarr";
  };

  services.nginx.virtualHosts."sonarr.${sld}" = {
    listenAddresses = [ "10.42.42.1" ];
    forceSSL = true;
    useACMEHost = "sonarr.${sld}";
    locations."/" = { proxyPass = "http://127.0.0.1:8989"; };

    extraConfig = ''
       proxy_set_header Accept-Encoding "";
       sub_filter
      '</head>'
      '<link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/base/sonarr/sonarr-base.css">
      <link rel="stylesheet" type="text/css" href="https://theme-park.dev/css/addons/sonarr/sonarr-darker/sonarr-darker.css">
      </head>';
      sub_filter_once on;
    '';
  };

  services.radarr = {
    enable = true;
    group = "media";
    dataDir = "${dataDir}/radarr";
    package = pkgs.callPackage (import ../../pkgs/radarr.nix) { };
  };
  services.nginx.virtualHosts."radarr.${sld}" = {
    listenAddresses = [ "10.42.42.1" ];

    forceSSL = true;
    useACMEHost = "radarr.${sld}";

    locations."/" = {
      proxyPass = "http://127.0.0.1:7878";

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

  services.bazarr = {
    enable = true;
    group = "media";
  };

  services.nginx.virtualHosts."bazarr.${sld}" = {
    listenAddresses = [ "10.42.42.1" ];

    forceSSL = true;
    useACMEHost = "bazarr.${sld}";

    locations."/" = { proxyPass = "http://127.0.0.1:6767"; };
  };

  services.jackett = {
    enable = true;
    package =
      # bring jackett from nixpkgs-unstable
      let
        pkgs = import inputs.nixpkgs-unstable {
          system = "x86_64-linux";
        };
      in
      pkgs.jackett;

    group = "media";
    dataDir = "${ dataDir}/jackett";
  };

  services.nginx.virtualHosts."jackett.${sld}" = {

    forceSSL = true;
    useACMEHost = "jackett.${sld}";

    listenAddresses = [ "10.42.42.1" ];
    locations."/" = { proxyPass = "http://127.0.0.1:9117"; };
  };
}
