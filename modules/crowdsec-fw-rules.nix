{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.crowdsec-firewall;
in
{
  options.services.crowdsec-firewall = {
    enable = lib.mkEnableOption "Crowdsec firewall";
  };

  config =
    let
      path = with pkgs; [ nftables ];

      stop =

        pkgs.writeText "crowdsec-firewall-stop.nft" ''
          table inet crowdsec-firewall
          delete table ip crowdsec-firewall
        '';

      start = pkgs.writeText "crowdsec-firewall-start.nft" ''
        include "${stop}"
        table inet crowdsec-firewall {
          chain output {
            type filter hook filter priority filter-10; policy accept;
            }
        }
      '';
    in
    lib.mkIf cfg.enable

      {
        systemd.services.crowdsec-firewall = {
          description = "Crowdsec firewall";
          after = [ "sysinit.target" ];
          before = [
            "network-pre.target"
            "shutdown.target"
          ];
          conflicts = [ "shutdown.target" ];
          wants = [
            "network-pre.target"
            "sysinit.target"
          ];
          wantedBy = [ "multi-user.target" ];
          inherit path;
          reloadIfChanged = true;

          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecSearchPath = lib.strings.makeSearchPath "bin" path;
            ExecStart = [ "nft -f ${start}" ];
            ExecStop = [ "nft -f ${stop}" ];
            ExecReload = [ "nft -f ${start}" ];
          };
          unitConfig.DefaultDependencies = false;
        };
      };
}
