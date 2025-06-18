{ self, config, ... }:
{

  imports = [
    "${self}/modules/qos.nix"
    "${self}/modules/persist-fwmarks.nix"
  ];

  #networking.useNetworkd = true;

  /*
    systemd.network = {
      enable = true;
      netdevs = {
        "41-ifb3eth" = {
          netdevConfig = {
            Description = "Immediate Functional Block netdev for eth";
            Kind = "ifb";
            Name = "ifb3eth";
          };
        };
      };
      networks = {
        "41-ifb3eth" = {
          name = "ifb3eth";
          networkConfig = {
            Description = "Immediate Functional Block network for eth";
          };

        };
      };
    };
  */

  services.persistFirewallMarks.enable = true;
  networking.interfaces.eth0.qos.ingress = {
    name = "ingress";
    filters = [
      "protocol ip u32 match u32 0 0 action ctinfo cpmark action mirred egress redirect dev ifb00"
    ];
  };

  networking.interfaces.ifb00 =
    let
      getTcObjectByName = iface: name: config.networking.interfaces.${iface}.qos.allObjectsMap.${name};

      fetchHandle = name: (getTcObjectByName "ifb00" name).handle;
      fetchFirewallMark =
        name:
        let
          obj = getTcObjectByName "ifb00" name;
        in
        if obj.fwmark == null then
          throw "${obj.name} has no firewall mark associate with it"
        else
          builtins.toString obj.fwmark;
    in

    {
      ifb = true;

      qos.root = {
        type = "qdisc";
        qdiscType = "htb";
        name = "root";
        default = "download-unmatched";

        filters = [
          # download-real-time
          "protocol ip prio 100 handle ${fetchFirewallMark "download-real-time"} fw classid ${fetchHandle "download-real-time"}"
          # download-general
          "protocol ip prio 101 handle ${fetchFirewallMark "download-general"} fw classid ${fetchHandle "download-general"}"
          # download-jellyfin
          "protocol ip prio 102 handle ${fetchFirewallMark "download-jellyfin"} fw classid ${fetchHandle "download-jellyfin"}"
          # download-lancache
          "protocol ip prio 103 handle ${fetchFirewallMark "download-lancache"} fw classid ${fetchHandle "download-lancache"}"
        ];
        children = [
          {
            name = "global";
            type = "class";
            classType = "htb";
            #parent = "1:";
            #id = 15;
            rate = "1gbit";

            # eth0 (max 1Gbps)
            #   - internet traffic (rate: 40Mbps)(ceil:40Mbps)
            children = [
              {
                type = "class";
                classType = "htb";
                name = "internet";
                rate = "40mbit";
                ceil = "40mbit";
                children = [
                  # highest priority class.
                  # ssh traffic

                  {
                    type = "class";
                    classType = "htb";
                    name = "download-high-priority";
                    rate = "2mbit";
                    ceil = "2mbit";
                    priority = 1;
                    fwmark = 2;

                    children = [
                      {
                        type = "qdisc";
                        name = "download-high-priority-inner";
                        qdiscType = "sfq";
                        perturb = "10";
                      }
                    ];
                  }

                  # dns/udp/realtime traffic/game traffic
                  {
                    type = "class";
                    classType = "htb";
                    name = "download-real-time";
                    rate = "3mbit";
                    ceil = "3mbit";
                    priority = 2;
                    fwmark = 3;
                    children = [
                      {
                        type = "qdisc";
                        name = "download-real-time-inner";
                        qdiscType = "sfq";
                        perturb = "10";
                      }
                    ];
                  }
                  # jellyfin traffic
                  {
                    type = "class";
                    classType = "htb";
                    name = "download-jellyfin";
                    rate = "10mbit";
                    ceil = "30mbit";
                    priority = 3;
                    fwmark = 4;
                    children = [
                      {
                        type = "qdisc";
                        name = "download-jellyfin-inner";
                        qdiscType = "sfq";
                        perturb = "10";
                      }
                    ];
                  }

                  # general https/http traffic
                  # todo: split these further
                  # youtube traffic
                  # cache.nixos.org
                  # cachix
                  {
                    type = "class";
                    classType = "htb";
                    name = "download-general";
                    rate = "10mbit";
                    ceil = "30mbit";
                    priority = 4;
                    fwmark = 5;
                    children = [
                      {
                        type = "qdisc";
                        name = "download-general-inner";
                        qdiscType = "sfq";
                        perturb = "10";
                      }
                    ];
                  }

                  # lancache downloads
                  {
                    type = "class";
                    classType = "htb";
                    name = "download-lancache";
                    rate = "10Mbit";
                    ceil = "25Mbit";
                    fwmark = 6;
                    priority = 6;
                    children = [
                      {
                        type = "qdisc";
                        name = "download-lancache-inner";
                        qdiscType = "sfq";
                        perturb = "10";
                      }
                    ];
                  }
                ];
              }
              {
                type = "class";
                classType = "htb";
                name = "download-unmatched";
                rate = "40mbit";
                ceil = "40mbit";
                priority = 5;
                fwmark = 1;
                children = [
                  {
                    type = "qdisc";
                    name = "download-unmatched-inner";
                    qdiscType = "sfq";
                    perturb = "10";
                  }
                ];
              }
            ];
          }
        ];
      };
    };
}
