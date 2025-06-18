# https://lartc.org/howto/lartc.cookbook.fullnat.intro.html
# https://forum.openwrt.org/t/qos-how-iptables-classify-nftables-meta-priority-set-really-works/80537
# This uses just nftables to do traffic control which doesn't work out so well
# https://gist.github.com/gaoyifan/6c4457ff78184a8f5204ee5d6d58bddd

# https://ben.land/post/2020/12/28/network-traffic-priority/

# nftables can match raw headers
# https://wiki.wireshark.org/BitTorrent
# http://web.archive.org/web/20081120183021/http://hippie.oofle.com/protocols/bittorrent
# udp will be prioritized first with a rate of 3 Mbps and max of 5 Mbps
# NOTE: we do HTTPS requests for dns

# https://docs.netgate.com/pfsense/en/latest/services/upnp.html

# good doc to figure out what to do
# https://github.com/netdata/netdata/issues/4563#issuecomment-455711973

# redhat walkthough
# https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/configuring_and_managing_networking/linux-traffic-control_configuring-and-managing-networking#configuring-the-rate-limiting-of-packets-by-using-the-tc-ctinfo-utility_linux-traffic-control
{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
with lib.types;
/*
  qos.interfaces.${interface}.root special class id 0
  qos.intefaces.${interface}.ingress special ffff
  UNANSWERED QUESTIONS:
  cn HTB can nest in HTB?
  can I attach multiple qdiscs to root? If so how does it work?

  The numbering of handles for classes and qdiscs

  major

      This parameter is completely free of meaning to the kernel. The user may use an arbitrary numbering scheme, however all objects in the traffic control structure with the same parent must share a major handle number. Conventional numbering schemes start at 1 for objects attached directly to the root qdisc.
  minor

      This parameter unambiguously identifies the object as a qdisc if minor is 0. Any other value identifies the object as a class. All classes sharing a parent must have unique minor numbers.
*/

let

  escapeNuShellString =
    str:
    let
      forwardSlash = "\\";
      escaped =
        replaceStrings
          [
            "${forwardSlash}"
            "\""
            "/"
            "\n"
            "\r"
            "\t"
          ]
          (map (c: "${forwardSlash}${c}") [
            "${forwardSlash}"
            "\""
            "/"
            "n"
            "r"
            "t"

          ])
          (toString str);
    in
    ''"${escaped}"'';

  # https://github.com/NixOS/nixpkgs/pull/254790
  # A type that is one of several submodules, similiar to types.oneOf but is usable inside attrsOf or listOf
  # submodules need an option with a type str which is used to find the corresponding type
  taggedSubmodule =
    {
      discriminator,
      types,
      specialArgs ? { },
    }:
    mkOptionType rec {
      name = "taggedSubmodule";
      description = "one of ${concatStringsSep "," (attrNames types)}";
      check =
        x:
        if x ? ${discriminator} then
          types.${x.${discriminator}}.check x
        else
          throw "No discriminator('${discriminator}') option set in:\n${lib.generators.toPretty { } x}";
      merge =
        loc:
        foldl' (
          _res: def:
          types.${def.value.${discriminator}}.merge loc [
            (lib.recursiveUpdate { value._module.args = specialArgs; } def)
          ]
        ) { };
      nestedTypes = types;
    };

  # https://github.com/Misterio77/nix-colors/blob/b92df8f5eb1fa20d8e09810c03c9dc0d94ef2820/lib/core/conversions.nix#L87
  # TODO: move this to a utility import
  hexToDecMap = {
    "0" = 0;
    "1" = 1;
    "2" = 2;
    "3" = 3;
    "4" = 4;
    "5" = 5;
    "6" = 6;
    "7" = 7;
    "8" = 8;
    "9" = 9;
    "a" = 10;
    "b" = 11;
    "c" = 12;
    "d" = 13;
    "e" = 14;
    "f" = 15;
  };
  /*
    Converts a hexadecimal character to decimal.
     Only takes a string of length 1.

     Type: hexCharToDec :: string -> int

     Args:
       hex: A hexadecimal character.

     Example:
       hexCharToDec "5"
       => 5
       hexCharToDec "e"
       => 14
       hexCharToDec "A"
       => 10
  */
  hexCharToDec =
    hex:
    let
      inherit (lib) toLower;
      lowerHex = toLower hex;
    in
    if builtins.stringLength hex != 1 then
      throw "Function only accepts a single character."
    else if hexToDecMap ? ${lowerHex} then
      hexToDecMap."${lowerHex}"
    else
      throw "Character ${hex} is not a hexadecimal value.";

  pow = value: exp: builtins.foldl' builtins.mul 1 (builtins.genList (_: value) exp);

  /*
    Conversion from base 16 to base 10 with a exponent. Is of the form
    scalar * 16 ** exponent.

    Type: base16To10 :: int -> int -> int

    Args:
      exponent: The exponent for the base, 16.
      scalar: The value to multiple to the exponentiated base.

    Example:
      base16To10 0 11
      => 11
      base16To10 1 3
      => 48
      base16To10 2 7
      1792
      base16To10 3 14
      57344
  */
  base16To10 = exponent: scalar: scalar * pow 16 exponent;

  /*
    Converts from hexadecimal to decimal.

    Type: hexToDec :: string -> int

    Args:
      hex: A hexadecimal string.

    Example:
      hexadecimal "12"
      => 18
      hexadecimal "FF"
      => 255
      hexadecimal "abcdef"
      => 11259375
  */
  hexToDec =
    hex:
    let
      inherit (lib)
        stringToCharacters
        reverseList
        imap0
        foldl
        ;
      decimals = builtins.map hexCharToDec (stringToCharacters hex);
      decimalsAscending = reverseList decimals;
      decimalsPowered = imap0 base16To10 decimalsAscending;
    in
    foldl builtins.add 0 decimalsPowered;

  flattenGraph =
    {
      # integer
      index ? 0,
      # integer
      parentIndex ? null,
      children ? [ ],
      path ? [ ],
      ...
    }@props:
    let
      rootIndex = index;
      nodeChildren =
        (lib.foldl
          (
            {
              index,
              acc,
              i,
            }:
            child:

            let
              grandChildren = flattenGraph (
                child
                // {
                  index = index + 1;
                  parentIndex = rootIndex;
                  path = path ++ [
                    "children"
                    i
                  ];
                }
              );
            in
            {
              index = index + (builtins.length grandChildren);
              acc = acc ++ grandChildren;
              i = i + 1;
            }
          )
          {
            inherit index;
            acc = [ ];
            i = 0;
          }
          children
        ).acc;
    in

    [
      (
        props
        // {
          inherit index;
          children = lib.pipe nodeChildren [
            (filter (child: child.parentIndex == index))
            (map (child: child.index))
          ];
          inherit parentIndex;
          inherit path;
        }
      )
    ]
    ++ nodeChildren;
  commonOptions =
    let
      # TODO: allow classes to use 65535 as the minor id
      hexId =
        let
          regexp = # regex
            "(0x)?([a-fA-F0-9]+)";
        in

        types.str
        // {
          description = "hex representation of a number between 1 and 65534";
          check =
            value:
            let
              match = builtins.match regexp value;
              valueSuffix = builtins.elemAt match 1;
              valueSuffixAsInt = hexToDec valueSuffix;
            in
            (builtins.typeOf value) == "string"
            && match != null
            && valueSuffixAsInt > 0
            && valueSuffixAsInt <= 65534;

          apply =
            value:
            let
              match = builtins.match regexp value;
            in
            "0x" + (lib.toLower (builtins.elemAt match 1));
        };
    in

    {

      id = lib.mkOption {
        # TODO: allow hex here
        # 0 is not allowed
        # 0xffff(65535) is not allowed
        type = types.nullOr (types.either (types.ints.between 1 65534) hexId);
        #(types.functionTo (types.functionTo types.ints.u16));
        description = "Id of the tc object. Leave it as null to autogenerate an id";
        default = null;
        apply =
          value:
          if builtins.typeOf value == "int" then lib.toLower (lib.trivial.toHexString value) else value;
      };

      # name is required
      name = lib.mkOption {
        type = types.str;
        description = "name of the traffic class.";
      };

      fwmark = lib.mkOption {
        description = "The firewall mark attached to the class/qdisc";
        type = types.nullOr types.ints.u16;
        default = null;
      };

      filters = lib.mkOption {
        description = "TC filters to add";
        type = types.listOf types.str;
        default = [ ];
      };
    };

  commonOptionsExtra = {
    handle = lib.mkOption {
      type = types.str;
      description = "full tc handle of the object in major:minor format";
    };

    interfaceName = lib.mkOption {
      type = types.str;
      description = "the interface that the object is attached to";
    };

  };

  mkCommonOptions =
    {
      allowId ? true,
      extraOptions ? { },
    }:
    (builtins.removeAttrs commonOptions (lib.optional (!allowId) "id")) // extraOptions;

  HtbClassType =
    args:
    types.submodule {
      options = (mkCommonOptions args) // {
        type = lib.mkOption {
          type = types.str;
          default = "class";
        };

        classType = lib.mkOption {
          type = types.str;
          default = "htb";
        };

        rate = lib.mkOption {
          type = types.str;
          description = "Guaranteed rate for the traffic class.";
        };

        ceil = lib.mkOption {
          type = types.nullOr types.str;
          description = "Maximum rate for the traffic class.";
          default = null;
        };

        priority = lib.mkOption {
          type = types.nullOr types.int;
          description = "Priority of the traffic class.";
          default = null;
        };

        cburst = lib.mkOption {
          type = types.nullOr types.str;
          description = ''
            Amount of bytes that can be burst at 'infinite' speed, in other words, as
            fast as the interface can transmit them. For perfect evening out, should be
            equal to at most one average packet.  Should be at least as high as the highest
            cburst of all children.
          '';
          default = null;
        };

        burst = lib.mkOption {
          type = types.nullOr types.str;
          description = ''
            Amount of bytes that can be burst at ceil speed, in excess of the configured rate.
            Should be at least as high as the highest burst of all children.
          '';
          default = null;
        };

        children = lib.mkOption {
          type = types.listOf (QdiscOrClassType { });
          description = "Nested traffic classes.";
          default = [ ];
        };

      };
    };

  CakeQdiscType =
    args:
    types.submodule {
      options = (mkCommonOptions args) // {
        type = lib.mkOption {
          type = types.str;
          default = "qdisc";
        };

        qdiscType = lib.mkOption {
          type = types.str;
          default = "cake";
        };

        rate = lib.mkOption {
          type = types.oneOf [
            # specify bandwidth
            types.str
            (types.oneOf [
              "unlimited"
              "autorate-ingress"
            ])
          ];
          default = "unlimited";
        };

        # initialRate if autorate-ingress is the selected shaping policy
        initialRate = lib.mkOption {
          type = types.nullOr types.str;
          default = null;
        };

        rtt = lib.mkOption {
          type = types.oneOf [
            # specify time
            types.str
            (types.oneOf [
              "datacentre"
              "lan"
              "metro"
              "regional"
              "internet"
              "oceanic"
              "satellite"
              "interplanetary"
            ])
          ];

          default = "internet";
        };

        tinMode = lib.mkOption {
          type = types.oneOf [
            "besteffort"
            "diffserv8"
            "diffserv4"
            "diffserv3"
          ];
          default = "diffserv3";
        };

        flowIsolation = lib.mkOption {
          type = types.oneOf [
            "flowblind"
            "srchost"
            "dsthost"
            "hosts"
            "flows"
            "dual-srchost"
            "dual-dsthost"
            "triple-isolate"
          ];

          default = "triple-isolate";
        };

        nat = lib.mkOption {
          type = types.bool;
          default = false;
        };

        wash = lib.mkOption {
          type = types.bool;
          default = false;
        };

        splitGso = lib.mkOption {
          type = types.bool;
          default = true;
        };

        ackFilter = lib.mkOption {
          type = types.either [
            types.bool
            (types.oneOf [ "aggressive" ])
          ];
          default = true;
        };

        memLimit = lib.mkOption {
          type = types.nullOr types.ints.positive;
          default = null;
        };

        fwmarkMask = lib.mkOption {
          type = types.nullOr types.ints.positive;
          default = null;
        };

        atm = lib.mkOption {
          type = types.nullOr (
            types.either [
              types.bool
              (types.oneOf [ "ptm" ])
            ]
          );
          default = null;
        };

        overhead = lib.mkOption {
          type = types.either [
            (types.ints.between 0 256)
            (types.oneOf [
              "conservative"
              "raw"
              # these will set mpu/atm/overhead values
              "pppoa-vcmux"
              "pppoa-llc"
              "pppoe-vcmux"
              "pppoe-llcsnap"
              "bridged-vcmux"
              "bridged-llcsnap"
              "ipoa-vcmux"
              "ipoa-llcsnap"
              "pppoe-ptm"
              "bridged-ptm"
              "docsis"
              "ethernet"
              "ether-vlan"
            ])
          ];
          default = "raw";
        };

        mpu = lib.mkOption {
          type = types.nullOr (types.ints.between 0 256);
          default = null;
        };

        direction = lib.mkOption {
          type = types.oneOf [
            "ingress"
            "egress"
          ];
          default = "egress";
        };
      };
    };

  SfqQdiscType =
    args:
    types.submodule {
      options = (mkCommonOptions args) // {
        type = lib.mkOption {
          type = types.str;
          default = "qdisc";
        };

        qdiscType = lib.mkOption {
          type = types.str;
          default = "sfq";
        };

        # sfq's default is 0
        perturb = lib.mkOption {
          type = types.str;
          default = "0";
        };
      };
    };

  HtbQdiscType =
    args:
    types.submodule {
      options = (mkCommonOptions args) // {
        type = lib.mkOption {
          type = types.str;
          default = "qdisc";
        };

        qdiscType = lib.mkOption {
          type = types.str;
          default = "htb";
        };

        name = lib.mkOption {
          type = types.str;
          description = "Name of the traffic class.";
        };

        default = lib.mkOption {
          type = types.nullOr types.str;
          description = "The name of the class to which all the unclassified traffic goes into";
          default = null;
        };

        children = lib.mkOption {
          type = types.listOf (ClassType (args // { allowId = true; }));
          description = "Nested traffic classes.";
          default = [ ];
        };
      };
    };

  IngressQdiscType =
    args:
    types.submodule {
      options = (mkCommonOptions args) // {
        type = lib.mkOption {
          type = types.str;
          default = "qdisc";
        };

        qdiscType = lib.mkOption {
          type = types.str;
          default = "ingress";
        };

        name = lib.mkOption {
          type = types.str;
          description = "Name of the traffic class.";
        };
      };
    };

  ClassType =
    args:
    taggedSubmodule {
      discriminator = "classType";
      types = {
        htb = HtbClassType args;
      };
    };

  QdiscType =
    args:
    taggedSubmodule {
      discriminator = "qdiscType";
      types = {
        htb = HtbQdiscType args;
        sfq = SfqQdiscType args;
        cake = CakeQdiscType args;
      };
    };

  QdiscOrClassType =
    args:
    taggedSubmodule {
      discriminator = "type";
      types = {
        class = ClassType args;
        qdisc = QdiscType args;
      };
    };

  getSiblingIndex =
    tcGraph: index:
    let
      node = builtins.elemAt tcGraph index;
      zeroBasedSiblingIndex =
        # qdisc sibling indexes are global throughout the interface
        if node.type == "qdisc" then
          builtins.length (
            builtins.filter (candidate: candidate.type == "qdisc") (lib.lists.take node.index tcGraph)
          )
        else
          builtins.length (
            builtins.filter (
              candidate: candidate.type == "class" && candidate.parentIndex == node.parentIndex
            ) (lib.lists.take node.index tcGraph)
          );

    in
    zeroBasedSiblingIndex + 1;

  getHandle =
    tcGraph: index:
    (
      let
        node = builtins.elemAt tcGraph index;
      in
      if node.type == "qdisc" then
        {
          major = if node.id != null then node.id else getSiblingIndex index;
          minor = "0";
        }
      else
        # making an assertion here. a class's parent will always be a qdisc
        {
          inherit ((getHandle tcGraph node.parentIndex)) major;
          minor = if node.id != null then node.id else getSiblingIndex tcGraph index;
        }
    );

  getTypeIndex =
    tcGraph:
    {
      nodeIndex,
      parentId,
      seenIds,
    }:
    let
      node = builtins.elemAt tcGraph nodeIndex;
      startIndex = getSiblingIndex tcGraph nodeIndex;

      findUnclaimedId =
        index:
        if
          builtins.elem {
            major = parentId;
            minor = lib.toLower (lib.trivial.toHexString index);
          } seenIds
        then
          findUnclaimedId (index + 1)
        else

          let
            final = lib.toLower (lib.trivial.toHexString index);
          in
          if node.type == "qdisc" then
            {
              major = final;
              minor = "0";
              source = "typeIndex";
              id = final;
            }
          else
            {
              major = parentId;
              minor = final;
              source = "typeIndex";
              id = final;
            };
    in
    findUnclaimedId startIndex;

  tcGraphWithIds =
    tcGraph:
    (lib.foldl
      (
        {
          acc,
          seenIds,
          unclaimedIds,
        }:
        node:

        let

          unclaimedSiblings = builtins.filter (
            unclaimedId:
            if node.type == "qdisc" then unclaimedId.minor == "0" else unclaimedId.major == parentId
          ) unclaimedIds;

          firstUnclaimedSibling =
            let
              first = if builtins.length unclaimedSiblings > 0 then builtins.head unclaimedSiblings else null;
            in

            lib.mapNullable (
              firstUnclaimedSibling:
              if node.type == "qdisc" then
                firstUnclaimedSibling
                // {
                  source = "unclaimed";
                  id = firstUnclaimedSibling.major;
                }
              else
                firstUnclaimedSibling
                // {
                  source = "unclaimed";
                  id = firstUnclaimedSibling.minor;
                }
            ) first;

          # if the node type is qdisc, then we use the qdisc's id:0 as the handle
          # parent will not be null for classes as classes can only exist as children
          nodeId =
            if node.id == null then
              if firstUnclaimedSibling != null then firstUnclaimedSibling else typeIndex
            else if node.type == "qdisc" then
              {
                major = node.id;
                minor = "0";
                source = "static";
                inherit (node) id;
              }
            else
              {
                major = parentId;
                minor = node.id;
                source = "static";
                inherit (node) id;
              };

          findFirstQdiscParent =
            node:
            if node.type == "qdisc" || node.parentIndex == null then
              node
            else
              let
                parent = lib.findFirst (candidate: candidate.index == node.parentIndex) null acc;
              in
              if parent == null then throw "failed to find a parent node" else findFirstQdiscParent parent;

          parentId = (findFirstQdiscParent node).id;

          typeIndex = getTypeIndex tcGraph {
            nodeIndex = node.index;
            inherit parentId;
            inherit seenIds;
          };

          nodeWithNodeId = node // {
            handle = nodeId.major + ":" + nodeId.minor;
            inherit (nodeId) id major minor;
          };
        in

        {
          acc = acc ++ [ nodeWithNodeId ];
          seenIds = seenIds ++ [ { inherit (nodeId) major minor; } ];
          unclaimedIds = lib.pipe unclaimedIds [
            (builtins.filter (
              candidate: ({ inherit (candidate) major minor; } != { inherit (nodeId) major minor; })
            ))
            (
              unclaimedIds:
              unclaimedIds
              ++ (lib.optional (nodeId.source == "static" || nodeId.source == "unclaimed") (
                typeIndex // { source = "unclaimed"; }
              ))
            )
          ];
        }
      )
      {
        acc = [ ];
        # take all the manually defined ids and generate {major,minor} pairs for them
        seenIds = lib.pipe tcGraph [
          (filter (node: node.id != null))
          (map (node: getHandle tcGraph node.index))
        ];

        unclaimedIds = [ ];
      }

      tcGraph
    );
in
{

  options = {
    networking.interfaces =

      lib.mkOption {

        type = types.attrsOf (
          types.submodule (
            { name, ... }:
            {
              options = {
                qos = lib.mkOption {
                  type = types.submodule {

                    options = {
                      interfaceName = mkOption {
                        type = types.str;
                        description = "The interface to apply";
                        default = name;
                        readOnly = true;
                      };
                      root = mkOption {
                        type = types.nullOr (QdiscType { });
                        default = null;
                      };
                      ingress = mkOption {
                        type = types.nullOr (IngressQdiscType {
                          allowId = false;
                        });
                        default = null;
                      };

                      allObjects = mkOption {
                        type = types.listOf (QdiscOrClassType {
                          allowId = true;
                          extraOptions = commonOptionsExtra;
                        });
                        readOnly = true;
                      };

                      allObjectsMap = mkOption {
                        type = types.attrsOf (QdiscOrClassType {
                          allowId = true;
                          extraOptions = commonOptionsExtra;
                        });
                        readOnly = true;
                      };
                    };
                  };
                  default = { };
                };

                ifb = mkOption {
                  type = with types; bool;
                  default = false;
                };
              };
            }
          )
        );

        apply =

          interfaces:
          let
            graph = lib.pipe interfaces [
              (lib.attrsets.mapAttrsToList (
                interfaceName: value: [
                  (lib.mapNullable (
                    root:
                    (
                      root
                      // {
                        rootQdisc = "root";
                        inherit interfaceName;
                      }
                    )

                  ) value.qos.root)
                  (lib.mapNullable (
                    ingress:
                    (
                      ingress
                      // {
                        inherit interfaceName;
                        rootQdisc = "ingress";

                        # ingress qdisc cannot have a class id other than 0xffff(65535)
                        # it appears to be silently ignored if you specify any other handle
                        id = "ffff";
                        children = [ ];
                      }
                    )
                  ) value.qos.ingress)
                ]
              ))

              lib.flatten
              (lib.filter (v: v != null))

              (lib.foldr (
                curr: acc:
                let
                  flattened = flattenGraph (
                    curr
                    // {
                      # the start index
                      index = builtins.length acc;
                      isRoot = true;
                    }
                  );
                in
                acc
                ++ (map (
                  v:
                  v
                  // {
                    inherit (curr) interfaceName rootQdisc;
                    isRoot = v.isRoot or false;
                  }
                ) flattened)
              ) [ ])
              tcGraphWithIds
              (x: x.acc)
            ];

            interfaceUpdates = lib.pipe interfaces [
              builtins.attrNames
              (map (
                interfaceName:
                let
                  filtered = builtins.filter (node: node.interfaceName == interfaceName) graph;
                in

                [
                  {
                    path = [
                      interfaceName
                      "qos"
                    ];
                    update = old: old // { allObjects = filtered; };
                  }

                  {
                    path = [
                      interfaceName
                      "qos"
                    ];
                    update =
                      old:
                      old
                      // {
                        allObjectsMap = builtins.listToAttrs (
                          map (x: {
                            inherit (x) name;
                            value = x;
                          }) filtered
                        );
                      };
                  }

                ]
              ))
              lib.flatten
            ];

          in

          lib.attrsets.updateManyAttrsByPath interfaceUpdates interfaces;

      };
  };

  # TODO: lib.mkIf
  config =

    let
      prefixNullableWith = str: lib.mapNullable (val: str + " " + (builtins.toString val));

      joinCommand =
        val:
        (lib.pipe val [
          (builtins.filter (chunk: chunk != null))
          (lib.concatStringsSep " ")
        ]);

      getParentNode =
        node:
        if node.parentIndex == null then
          null
        else
          lib.findFirst (
            candidate: candidate.index == node.parentIndex
          ) null config.networking.interfaces.${node.interfaceName}.qos.allObjects;

      htbClassToString =
        {
          rate ? null,
          ceil ? null,
          handle,
          priority ? null,
          cburst ? null,
          burst ? null,
          ...
        }@node:
        let
          parentNode = getParentNode node;
        in
        joinCommand [
          "tc"
          "class add"
          "dev ${node.interfaceName}"
          # every htb class will have a parent
          "parent ${parentNode.handle}"
          "classid ${handle}"
          "htb"
          (prefixNullableWith "rate" rate)
          (prefixNullableWith "ceil" ceil)
          (prefixNullableWith "cburst" cburst)
          (prefixNullableWith "burst" burst)
          "quantum 1514"
          (prefixNullableWith "prio" priority)
        ];

      htbQdiscToString =
        { handle, ... }@node:
        let
          parentNode = getParentNode node;
        in
        joinCommand [
          "tc"
          "qdisc add"
          "dev ${node.interfaceName}"
          (if node.parentIndex == null then node.rootQdisc else "parent ${parentNode.handle}")
          "handle ${handle}"
          "htb"
          (prefixNullableWith "default" (
            lib.mapNullable (
              _defaultChildName:
              config.networking.interfaces.${node.interfaceName}.qos.allObjectsMap.${node.default}.id
            ) node.default
          ))
        ];

      # tc qdisc add dev ${dev} parent ${classId} handle ${getId classId}: sfq perturb 10
      sfqQdiscToString =
        node:
        let
          parentNode = getParentNode node;
        in
        joinCommand [
          "tc"
          "qdisc add"
          "dev ${node.interfaceName}"
          (if node.parentIndex == null then node.rootQdisc else "parent ${parentNode.handle}")
          "handle ${node.handle}"
          "sfq"
          "perturb ${node.perturb}"
        ];

      ingressQdiscToString =
        node:
        joinCommand [
          "tc"
          "qdisc add"
          "dev ${node.interfaceName}"
          node.rootQdisc
        ];

      cakeQdiscToString =
        node:
        let
          boolToString =
            bool: str: dash:
            if bool then
              str
            else if dash then
              "no-" + str
            else
              "no" + str;

          bandwidth =
            if builtins.typeOf node.bandwidth == "string" then
              "bandwidth ${node.bandwidth}"
            else
              node.bandwidth;
          initialRate = prefixNullableWith "bandwidth" node.initialRate;
          rtt = if builtins.typeOf node.rtt == "string" then "rtt ${node.rtt}" else node.rtt;

          nat = boolToString node.nat "nat" false;
          wash = boolToString node.wash "nat" false;
          splitGso = boolToString node.splitGso "split-gso" true;
          ackFilter =
            if builtins.typeOf node.ackFilter == "bool" then
              boolToString node.ackFilter "ack-filter" true
            else
              node.ackFilter;
          memLimit = lib.pipe node.memLimit [
            (lib.mapNullable builtins.toString)
            (prefixNullableWith "memLimit")
          ];
          fwmarkMask = lib.pipe node.memLimit [
            (lib.mapNullable builtins.toString)
            (prefixNullableWith "fwmark")
          ];
          atm = if builtins.typeOf node.atm == "bool" then boolToString node.atm "atm" false else node.atm;
          overhead =
            if builtins.typeOf node.overhead == "int" then
              "overhead " + (builtins.toString node.overhead)
            else
              node.overhead;
        in

        joinCommand [
          "tc"
          "qdisc add"
          "dev ${node.interfaceName}"
          (if node.parentIndex == null then node.rootQdisc else "parent ${parentNode.handle}")
          "handle ${node.handle}"
          "cake"
          bandwidth
          # initialRate is only valid when rate mode is autorate-ingress
          initialRate
          rtt
          node.tinMode
          node.flowIsolation
          nat
          wash
          splitGso
          ackFilter
          memLimit
          fwmarkMask
          atm
          overhead
          node.direction

        ];

      tcObjectToString =
        node:
        if node.type == "qdisc" then
          if node.qdiscType == "htb" then
            htbQdiscToString node
          else if node.qdiscType == "sfq" then
            sfqQdiscToString node
          else if node.qdiscType == "cake" then
            cakeQdiscToString node
          else if node.qdiscType == "ingress" then
            ingressQdiscToString node
          else
            throw "unknown qdisc type: '${node.qdiscType}'"
        else if node.type == "class" then
          if node.classType == "htb" then
            htbClassToString node
          else
            throw "unknown qdisc type: '${node.classType}'"
        else
          throw "unknown node type: '${node.type}'";

    in
    {
      assertions = lib.flatten [
        (
          # two HTB assertions:
          # - an htb qdisc object may specify a minor id of a child that all
          # the unclassified traffic will be sent to. This module allows
          # specifying it via name but it HAS to exist.
          # - an htb class's default must not be attached to a different qdisc.
          # the command only allows you to specify the minor id meaning you
          # cannot use an tc object under a different qdisc as the default as
          # by convention(?) two handles that share the same major id belong under
          # the same qdisc.
          let
            htbsWithDefaults = lib.pipe config.networking.interfaces [
              (lib.attrsets.mapAttrsToList (
                _ifname: value:
                builtins.filter (
                  object: object.type == "qdisc" && object.qdiscType == "htb" && object.default != null
                ) value.qos.allObjects

              ))
              lib.flatten
              (lib.partition (
                qdisc: (config.networking.interfaces.${qdisc.interfaceName}.qos.allObjectsMap ? "${qdisc.default}")
              ))

            ];

            stringifyPath =
              node:
              let
                basePath = [ "networking.interfaces.${node.interfaceName}.qos.${node.rootQdisc}" ];
                path = basePath ++ node.path;
              in

              lib.pipe path [
                (lib.imap0 (
                  index: chunk:
                  if builtins.typeOf chunk == "string" then
                    (lib.optionalString (index > 0) ".") + chunk
                  else
                    "[" + builtins.toString chunk + "]"
                ))
                (lib.concatStringsSep "")

              ];

          in
          [
            {
              assertion = htbsWithDefaults.wrong == [ ];
              message = ''
                One or more HTB qdiscs specify default classes that does not exist:
                ${lib.pipe htbsWithDefaults.wrong [
                  (map (node: ''${"\t"} - ${stringifyPath node} (name: ${node.name}, default: ${node.default})''))
                  (lib.concatStringsSep "\n")
                ]}
              '';
            }
            (
              let
                qdiscsWithInvalidDefaults = lib.pipe htbsWithDefaults.right [
                  (map (qdisc: {
                    inherit qdisc;
                    defaultNode =
                      config.networking.interfaces.${qdisc.interfaceName}.qos.allObjectsMap.${qdisc.default};
                  }))
                  (filter ({ qdisc, defaultNode }: qdisc.major != defaultNode.major))
                ]

                ;
              in
              {
                assertion = qdiscsWithInvalidDefaults == [ ];
                message = ''
                  One or more HTB qdiscs points their default to objects that aren't related.
                  ${lib.pipe qdiscsWithInvalidDefaults [
                    (map (
                      { qdisc, defaultNode }:
                      ''${"\t"} - ${stringifyPath qdisc} (name: ${qdisc.name}, default: ${qdisc.default}, handle: ${qdisc.handle}) -> ${stringifyPath defaultNode} (name: ${defaultNode.name}, handle: ${defaultNode.handle})''
                    ))
                    (lib.concatStringsSep "\n")
                  ]}
                '';
              }
            )
          ]
        )

        (
          let
            virtualAndIfb = lib.pipe config.networking.interfaces [
              (lib.attrsets.mapAttrsToList (
                ifName: value: {
                  inherit ifName;
                  inherit value;
                }
              ))
              (builtins.filter ({ value, ifName }: value.virtual && value.ifb))
            ];

          in
          {
            assertion = virtualAndIfb == [ ];
            message = ''
              One or more interfaces have both `virtual` and `ifb` both set to true.
              ${lib.pipe virtualAndIfb [

                (map ({ ifName, value }: "\t - networking.interfaces.${ifName}"))
                (lib.concatStringsSep "\n")
              ]}
            '';
          }
        )
      ];

      #environment.etc."iproute2/tc_cls".text = ''
      #   # auto-generated by networking.qos module
      #  ${lib.concatStringsSep "\n" (map (class: "${class.classId}\t${class.name}") createdClasses)}
      #'';

      systemd.services =

        let
          prelude =
            #nu
            ''
              use std log

              $env.NU_LOG_FORMAT = "%ANSI_START%|%LEVEL%|%MSG%%ANSI_STOP%"

              def --wrapped run [name:string, ...args:string] {

                let full_command = [$name, ...$args] | str join " " 
                log info $"running command '($full_command)'"
                let result = run-external $name ...$args | complete

                if $result.exit_code != 0 { 

                  let name_span = (metadata $name).span;
                  let args_span = (metadata $args).span;
                  let span = {
                    start : $name_span.start,
                    end : $args_span.end
                  }
                  
                  def stringify-std-stream [name: string, output: string] {
                    if ($output | str trim) == "" {
                      return $in
                    }
                    $in | append $"($name):" | append ($output | split row "\n" | each { "  " + ( $in  | str trim ) })
                  }

                  let output = [] | stringify-std-stream "stdout" $result.stdout | stringify-std-stream "stderr" $result.stderr | do {
                    if $in != [] {
                      return $in 
                    }
                    [ "<no output>" ]
                  } | str join "\n" 

                  return (error make {
                    msg: $"command '($full_command)' failed with exit code: ($result.exit_code)"
                    label: {
                      text: $output,
                      span: $span
                    }
                  })
                }
                return $result.stdout
              }
            '';
          mkQosSetupService =
            ifName: allObjects:
            let
              deleteIngress =
                lib.optionalString (config.networking.interfaces.${ifName}.qos.ingress != null)
                  # nu
                  ''
                    let ingress = run tc -json qdisc show | from json | where kind == "ingress" and dev == $dev
                    # if there is a ingress qdisc with a non 0 handle, delete it
                    if $ingress != [] {
                      run tc qdisc del dev $dev ingress 
                    }
                  '';
              deleteRoot =
                lib.optionalString (config.networking.interfaces.${ifName}.qos.root != null)
                  # nu
                  ''
                    let root = run tc -json qdisc show | from json | where root? == true and handle != "0:" and dev == $dev
                    # if there is a root qdisc with a non 0 handle, delete it
                    if $root != [] {
                      run tc qdisc del root dev $dev
                    }
                  '';
              clean = # nu
                ''
                  ${prelude}
                  let dev = ${escapeNuShellString ifName};
                  ${deleteIngress}
                  ${deleteRoot}
                '';
              start =
                pkgs.writeText "qos-${ifName}-start.nu"
                  # nu
                  ''
                    ${clean}

                    ${lib.pipe allObjects [
                      (lib.map tcObjectToString)
                      (lib.map (command: "run ${command}"))
                      (lib.concatStringsSep "\n")
                    ]}

                    # filters
                    ${lib.pipe allObjects [
                      (builtins.filter (obj: builtins.length obj.filters > 0))
                      (lib.map (
                        obj:
                        (lib.map (filter: {
                          inherit filter;
                          parent = obj;
                        }) obj.filters)
                      ))
                      lib.flatten
                      (lib.map (
                        { filter, parent }:
                        "run tc filter add dev ${parent.interfaceName} parent ${parent.handle} " + filter
                      ))
                      (lib.concatStringsSep "\n")
                    ]}

                  '';
              stop =
                pkgs.writeText "qos-${ifName}-stop.nu"
                  # nu
                  ''
                    ${clean}
                  '';
              ifbServiceValue = lib.mkIf config.networking.interfaces.${ifName}.ifb [ "ifb-${ifName}.service" ];
            in
            {
              description = "Quality of Service Setup for ${ifName}";
              after = lib.mkMerge [
                [ "sysinit.target" ]
                ifbServiceValue
              ];
              before = [
                "network-pre.target"
                "shutdown.target"
              ];
              conflicts = [ "shutdown.target" ];
              wants = [
                "network-pre.target"
                "sysinit.target"
              ];

              # wait for the ifb
              requires = ifbServiceValue;

              wantedBy = [ "multi-user.target" ];

              restartIfChanged = true;

              path = with pkgs; [
                iproute2
                nushell
              ];

              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = [ ''${pkgs.nushell}/bin/nu ${start}'' ];
                ExecStop = [ ''${pkgs.nushell}/bin/nu ${stop}'' ];
              };

            };

          mkIfbSetupService =
            interfaceName: _value:
            let
              reset =
                #nu
                ''
                  let interface_name = ${escapeNuShellString interfaceName}
                  let ifb = run ip -j -details link show type ifb | from json | where { $in != {} } | where ifname == $interface_name
                  # if ifb exists,
                  if ( $ifb | length ) > 0 {
                    run ip link delete $interface_name
                  }
                '';

              start =
                pkgs.writeText "ifb-${interfaceName}-start.nu"
                  # nu
                  ''
                    ${prelude}
                    ${reset}
                    # create the ifb
                    ip link add $interface_name type ifb
                    # bring up interface
                    ip link set dev $interface_name up
                  '';
              stop =
                pkgs.writeText "ifb-${interfaceName}-stop.nu"
                  # nu
                  ''
                    ${prelude}
                    ${reset}
                  '';
            in

            {
              description = "Immediate Functional Block Device ${interfaceName} Setup";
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

              restartIfChanged = true;

              path = with pkgs; [
                iproute2
                nushell
              ];

              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = [ ''${pkgs.nushell}/bin/nu ${start}'' ];
                ExecStop = [ ''${pkgs.nushell}/bin/nu ${stop}'' ];
              };
            };

          qosServicesForInterfaces = lib.mapAttrs' (
            interfaceName: value:
            lib.nameValuePair "qos-${interfaceName}" (mkQosSetupService interfaceName value.qos.allObjects)
          ) config.networking.interfaces;

          ifbSetupServices = lib.pipe config.networking.interfaces [
            (lib.attrsets.filterAttrs (_interfaceName: value: value.ifb))
            (lib.attrsets.mapAttrs' (
              interfaceName: value:
              lib.nameValuePair "ifb-${interfaceName}" (mkIfbSetupService interfaceName value)
            ))
          ];

          overrideDefaultServices = lib.pipe config.networking.interfaces [
            (lib.attrsets.filterAttrs (_interfaceName: value: value.ifb))
            (lib.attrsets.mapAttrs' (
              interfaceName: _value:
              lib.nameValuePair "network-addresses-${interfaceName}" { enable = lib.mkForce false; }
            ))
          ];

        in
        qosServicesForInterfaces // ifbSetupServices // overrideDefaultServices;
    };
}
