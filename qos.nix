# https://ben.land/post/2020/12/28/network-traffic-priority/
# any kind of udp connections, dns requests, realtime stuff
# TODO: filter out bittorrent

# nftables can match raw headers
# https://wiki.wireshark.org/BitTorrent
# http://web.archive.org/web/20081120183021/http://hippie.oofle.com/protocols/bittorrent
# udp will be prioritized first with a rate of 3 Mbps and max of 5 Mbps
# NOTE: we do HTTPS requests for dns

# https://docs.netgate.com/pfsense/en/latest/services/upnp.html

# good doc to figure out what to doc
# https://github.com/netdata/netdata/issues/4563#issuecomment-455711973
let
  inherit ((builtins.getFlake "nixpkgs")) lib legacyPackages;
  pkgs = legacyPackages.x86_64-linux;
  tc = "sudo tc";
  dev = "eth";
  prefixNullableWith = str: lib.mapNullable (val: str + " " + (builtins.toString val));
  getId = classId: builtins.elemAt (lib.splitString ":" classId) 1;
  mkCommand =
    {
      classId,
      parent,

      name,
      rate,
      ceil ? null,
      priority ? null,
      children ? [ ],
    }:
    let
      joinCommand =
        val:
        (lib.pipe val [
          (builtins.filter (chunk: chunk != null))
          (lib.concatStringsSep " ")
        ]);

      tcCommand = joinCommand [
        tc
        "class add dev"
        dev
        "parent ${toString parent}"
        "classid ${classId}"
        "htb"
        "rate ${rate}"
        (prefixNullableWith "ceil" ceil)
        "burst 15k"
        (prefixNullableWith "prio" priority)
      ];

    in
    lib.concatStringsSep "\n" (
      [
        "#${name}"
        "echo running '${tcCommand}'"
        tcCommand
      ]
      ++ (lib.optional (
        (builtins.length children) == 0
      ) "${tc} qdisc add dev ${dev} parent ${classId} handle ${getId classId}: sfq perturb 10")
    );

  mkClass =
    {
      id,
      parent,

      name,
      rate,
      ceil ? null,
      priority ? null,
      children ? [ ],
    }:
    let

      classId = parent + id;

      createdChildren = lib.imap1 (
        index: child:
        mkClass (
          child
          // {
            id = builtins.toString index;
            parent = classId;
          }
        )
      ) children;
    in

    [
      {
        inherit classId;
        inherit parent;
        inherit rate;
        inherit ceil;
        inherit priority;
        inherit name;
        children = createdChildren;
      }

    ]
    ++ createdChildren

  ;

  allClassesNested = mkClass {
    name = "global";
    parent = "1:";
    id = "1";
    rate = "1gbit";
    priority = 0;

    # eth0 (max 1Gbps)
    #   - internet traffic (rate: 30Mbps)(ceil:30Mbps)
    children = [
      {
        name = "upstream";
        rate = "30mbit";
        ceil = "30mbit";
        priority = 1;
        children = [
          # highest priority class.
          # SSH traffic

          {
            name = "high-priority-traffic";
            rate = "2mbit";
            ceil = "10mbit";
            priority = 3;
          }

          # DNS/UDP/Realtime Traffic/Game Traffic
          {
            name = "real-time-traffic";
            rate = "3mbit";
            ceil = "5mbit";
            priority = 4;
          }

          # General HTTPS/HTTP traffic
          # TODO: split these further
          # youtube traffic
          # cache.nixos.org
          # cachix
          {
            name = "general-traffic";
            rate = "5mbit";
            ceil = "25mbit";
            priority = 5;
          }

          # Jellyfin traffic
          {
            name = "jellyfin-traffic";
            rate = "15mbit";
            ceil = "25mbit";
            priority = 6;
          }
          # LanCache downloads
          {
            name = "lancache-download";
            rate = "10mbit";
            ceil = "25mbit";
            priority = 7;
          }
        ];
      }
      {
        name = "downstream";
        rate = "460mbit";
        ceil = "1gbit";

        children = [
          # local traffic rate over ethernet
          {
            name = "local-ethernet";
            rate = "400mbit";
            priority = 5;
          }
          # local traffic rate over wifi
          {
            name = "local-wifi";
            rate = "60mbit";
            priority = 6;
          }
        ];
      }
      {
        name = "unmatched";
        rate = "5mbps";
        ceil = "5mbps";
        priority = 6;
      }
    ];
  };

  allClasses = lib.flatten allClassesNested;
  classes = builtins.listToAttrs (
    map (x: {
      inherit (x) name;
      value = x;
    }) allClasses
  );

  tcConfig = pkgs.writeScriptBin "init" ''
    ${tc} qdisc del root dev ${dev}
    ${tc} qdisc add dev ${dev} root handle 1: htb default ${getId classes.unmatched.classId}
    ${lib.pipe allClasses [
      (lib.map mkCommand)
      (lib.concatStringsSep "\n\n")
    ]}
  '';

  tcClassFile = pkgs.writeTextDir "etc/iproute2/tc_cls" ''
    # Here is comment
    ${lib.concatStringsSep "\n" (map (class: "${class.classId}   ${class.name}") allClasses)}
  '';

  showScript = pkgs.writeScriptBin "show" ''
    ${tc} -cf ${tcClassFile}/etc/iproute2/tc_cls  -name  -graph  qdisc show  dev ${dev} 

    ${tc} -nm -cf ${tcClassFile}/etc/iproute2/tc_cls -graph  class show  dev ${dev} 
  '';

in

pkgs.symlinkJoin {
  name = "qos";
  paths = [
    tcConfig
    tcClassFile
    showScript
  ];
  postBuild = "echo links added";
}
