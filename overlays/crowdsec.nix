{ self, lib, ... }:
{
  nixpkgs.overlays =
    let
      mkCrowdsecPackage =
        {
          key,
          name,
          pkgs,
          self,
          ...
        }:
        let
          repo = builtins.fromJSON (builtins.readFile "${pkgs.crowdsec-manifest}");
          package = repo.${key}.${name};
          dependencies =
            lib.pipe
              [
                "collections"
                "parsers"
                "scenarios"
                "postoverflows"
                "contexts"
              ]
              [
                (map (
                  type:
                  map (
                    dependency:

                    if self.${type} ? "${dependency}" then
                      self.${type}.${dependency}
                    else
                      throw "failed to find dependency 'pkgs.crowdsecPackages.${type}.${dependency} for '${name}'"

                  ) (package.${type} or [ ])
                ))
                lib.flatten
              ];

          drv = pkgs.stdenvNoCC.mkDerivation {
            pname = name;
            inherit (package) version;
            phases = [ "buildPhase" ];
            buildInputs = with pkgs; [ nushell ];
            env = {
              CROWDSEC_PKG_SOURCE = package.path;
              CROWDSEC_PKG_TYPE = key;
              CROWDSEC_PKG_STAGE = package.stage or "";
            };
            buildPhase =
              let
                writer =
                  pkgs.writeText "fetch-dependencies.nu"
                    #nu
                    ''
                      let src = $env.CROWDSEC_PKG_SOURCE
                      let dest = do {
                        let basename = $src | path basename
                        [ $env.out $env.CROWDSEC_PKG_TYPE $env.CROWDSEC_PKG_STAGE $basename ] | filter {|v| $v != null } | path join
                      }
                      mkdir ($dest | path dirname )
                      ln -s $"${pkgs.crowdsec-hub}/($src)" $dest
                    '';
              in

              ''
                nu ${writer}
              '';
          };
        in
        pkgs.symlinkJoin {
          inherit name;
          paths = [ drv ] ++ dependencies;
        };
    in

    [
      (
        final: _prev:

        let
          repo = builtins.fromJSON (builtins.readFile "${final.crowdsec-manifest}");
        in
        {
          crowdsec-hub = final.callPackage "${self}/pkgs/crowdsec/hub.nix" { };
          crowdsec-manifest = final.callPackage "${self}/pkgs/crowdsec/manifest.nix" { };
          crowdsec = final.callPackage "${self}/pkgs/crowdsec/crowdsec.nix" { };
          crowdsec-firewall-bouncer =
            final.callPackage "${self}/pkgs/crowdsec/crowdsec-firewall-bouncer.nix"
              { };

          crowdsecPackages = lib.makeScope final.newScope (final': {

            collections = lib.makeScope final'.newScope (
              _final'':

              lib.attrsets.mapAttrs (
                name: _value:
                mkCrowdsecPackage {
                  key = "collections";
                  inherit name;
                  pkgs = final;
                  self = final';
                }
              ) repo.collections
            );

            parsers = lib.makeScope final'.newScope (
              _final'':

              lib.attrsets.mapAttrs (
                name: _value:
                mkCrowdsecPackage {
                  key = "parsers";
                  inherit name;
                  pkgs = final;
                  self = final';
                }
              ) repo.parsers
            );

            scenarios = lib.makeScope final'.newScope (
              _final'':

              lib.attrsets.mapAttrs (
                name: _value:
                mkCrowdsecPackage {
                  key = "scenarios";
                  inherit name;
                  pkgs = final;
                  self = final';
                }
              ) repo.scenarios
            );

            postoverflows = lib.makeScope final'.newScope (
              _final'':

              lib.attrsets.mapAttrs (
                name: _value:
                mkCrowdsecPackage {
                  key = "postoverflows";
                  inherit name;
                  pkgs = final;
                  self = final';
                }
              ) repo.postoverflows
            );

            contexts = lib.makeScope final'.newScope (
              _final'':

              lib.attrsets.mapAttrs (
                name: _value:
                mkCrowdsecPackage {
                  key = "contexts";
                  inherit name;
                  pkgs = final;
                  self = final';
                }
              ) repo.contexts
            );
          });
        }
      )
    ];
}
