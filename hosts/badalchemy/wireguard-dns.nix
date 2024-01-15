{ pkgs, ... }: {
  systemd.services.wireguard-dns-nat =

    let
      stopRules = pkgs.writeText "wg-dns-nat-stop.nft" ''
        table inet wg-dns-nat                                                 
        delete table inet wg-dns-nat
      '';
      startRules = pkgs.writeText "wg-dns-nat-start.nft" ''
        include "${stopRules}"                                  
        table inet wg-dns-nat {                                 
          chain do-nat {                                        
            ip daddr 172.16.30.10 counter dnat ip to 10.255.0.2 
            ip daddr 172.16.30.11 counter dnat ip to 10.255.0.2 
          }                                                     

          chain prerouting {                                    
            type nat hook prerouting priority dstnat;           
            jump do-nat                                         
          }                                                     

          chain output {                                        
            type nat hook output priority -100;                 
            jump do-nat                                         
          }                                                     

        }
      '';
      animateScript = ''
        nft -f ${startRules}
        ip route replace 172.16.30.10 dev wg-sg;
        ip route replace 172.16.30.11 dev wg-jp;
      '';

    in
    {
      description = "Wireguard DNS Distinction Service";
      after = [
        "network-pre.target"
        "wireguard-wg-sg.service"
        "wireguard-wg-jp.service"
      ];
      wants = [ "network.target" ];
      before = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      path = [ pkgs.nftables pkgs.iproute2 ];

      # TODO: does this affect things?
      unitConfig.ConditionCapability = "CAP_NET_ADMIN";
      unitConfig.DefaultDependencies = false;

      reloadIfChanged = true;

      script = animateScript;
      reload = animateScript;

      preStop = ''
        nft -f ${stopRules}
        ip route delete 172.16.30.10 dev wg-sg;
        ip route delete 172.16.30.11 dev wg-jp;
      '';

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
    };
}
