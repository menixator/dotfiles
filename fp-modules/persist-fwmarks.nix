{
  flake.modules.nixos.persist-fwmarks =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      cfg = config.services.persistFirewallMarks;
    in
    {
      options.services.persistFirewallMarks = {
        enable = lib.mkEnableOption "fwmark persistence rules for nftables";
      };

      config =
        let
          path = with pkgs; [ nftables ];

          stop =

            pkgs.writeText "persist-fwmarks-stop.nft" ''
              table ip nixos-persist-fwmarks
              delete table ip nixos-persist-fwmarks
            '';

          start =

            pkgs.writeText "persist-fwmarks-start.nft" ''
              include "${stop}"
              table ip nixos-persist-fwmarks {
                chain output {
                  type filter hook postrouting priority 4294967295; policy accept;
                    meta mark != {0, 1} ct mark set mark
                  }
              }
            '';
        in
        lib.mkIf cfg.enable

          {
            systemd.services.persist-fwmarks = {
              description = "fwmark persistence rules for nftables";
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
    };
}
