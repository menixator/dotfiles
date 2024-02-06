{ pkgs, inputs, ... }:

let dataDir = "/mnt/data/config";
in
{
  #open nginx port on wireguard interface
  networking.firewall.preRefuseRules = ''
    iifname "wg-admin" tcp dport 80 counter accept
  '';

  services.sonarr = {
    enable = true;
    group = "media";
    dataDir = "${dataDir}/sonarr";
  };

  services.nginx.virtualHosts."sonarr.apollo sonarr" = {
    listenAddresses = [ "10.42.42.1" ];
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
  services.nginx.virtualHosts."radarr.apollo radarr" = {
    listenAddresses = [ "10.42.42.1" ];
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

  services.nginx.virtualHosts."bazarr.apollo bazarr" = {
    listenAddresses = [ "10.42.42.1" ];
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

  services. nginx. virtualHosts."jackett.apollo jackett" = {
    listenAddresses = [ "10.42.42.1" ];
    locations."/" = { proxyPass = "http://127.0.0.1:9117"; };
  };
}
