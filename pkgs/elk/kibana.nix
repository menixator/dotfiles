{ inputs, ... }: {

  perSystem =
    {
      config,
      pkgs,
      system,
      lib,
      ...
    }:
    {
      overlayAttrs = lib.optionalAttrs (lib.meta.availableOn system config.packages.kibana) {
        inherit (config.packages) kibana;
      };

      packages.kibana = pkgs.callPackage (
        {
          lib,
          stdenv,
          makeWrapper,
          nodejs,
          coreutils,
          which,
          nushell,
          pkgs,
        }:

        stdenv.mkDerivation {
          pname = "kibana";
          version = inputs._meta.kibana.version;

          src = inputs.kibana;

          patches = [
            # Kibana specifies it specifically needs nodejs 10.15.2 but nodejs in nixpkgs is at 10.15.3.
            # The <nixpkgs/nixos/tests/elk.nix> test succeeds with this newer version so lets just
            # disable the version check.
          ];

          buildInputs = [ nushell ];
          nativeBuildInputs = [ makeWrapper ];

          installPhase =

            let
              fudgeVersionScript =
                pkgs.writeText "fudge-kibana-node-version.nu"
                  #nu
                  ''
                    open package.json | merge { engines: { node: $env.KIBANA_NODEJS_VERSION } } | save --force package.json
                  '';
            in
            #bash
            ''
              mkdir -p $out/libexec/kibana $out/bin
              env KIBANA_NODEJS_VERSION=${nodejs.version} nu ${fudgeVersionScript}

              mv * $out/libexec/kibana/
              rm -r $out/libexec/kibana/node
              for binary in kibana kibana-encryption-keys kibana-health-gateway kibana-keystore kibana-plugin kibana-setup kibana-verification-code;
              do
              makeWrapper $out/libexec/kibana/bin/$binary $out/bin/$binary \
                --prefix PATH : "${
                  lib.makeBinPath [
                    nodejs
                    coreutils
                    which
                  ]
                }"
              done

              sed -i 's@NODE=.*@NODE=${nodejs}/bin/node@' $out/libexec/kibana/bin/*

              sed -i 's@--openssl-legacy-provider@# --openssl-legacy-provider \#removed by derivation@' $out/libexec/kibana/config/node.options

              # Kibana prioritizes this directory if it exists for some fucking reason
              rm -rf $out/libexec/kibana/data
            '';

          meta = with lib; {
            description = "Visualize logs and time-stamped data";
            homepage = "http://www.elasticsearch.org/overview/kibana";
            license = licenses.elastic20;
            maintainers = with maintainers; [
              offline
              basvandijk
            ];
            platforms = with platforms; unix;
          };
        }

      ) { };

    };
}
