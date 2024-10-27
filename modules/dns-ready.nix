{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.dns-ready;
in
{
  options.services.dns-ready = {
    enable = lib.mkEnableOption "DNS ready check";
  };

  config = lib.mkIf cfg.enable {
    systemd.services.dns-ready = {
      path = with pkgs; [ unixtools.ping ];
      description = "dns ready check service";
      after = [ "network-online.target" ];
      before = [ "nss-lookup.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "nss-lookup.target" ];
      reloadIfChanged = true;

      script = ''until ping -c 1 google.com; do sleep 1; done'';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      unitConfig.DefaultDependencies = false;
    };
  };
}
