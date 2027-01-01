{ inputs, ... }: {

  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) elasticsearch;
      };

      packages.elasticsearch = pkgs.callPackage (
        {
          lib,
          stdenv,
          makeWrapper,
          jre_headless,
          util-linux,
          gnugrep,
          coreutils,
          autoPatchelfHook,
          zlib,
          dpkg,
        }:

        stdenv.mkDerivation {
          pname = "elasticsearch";
          version = inputs._meta.elasticsearch.version;
          src = builtins.fetchurl {
            name = "elasticsearch-${inputs._meta.elasticsearch.version}.deb";
            inherit (inputs._meta.elasticsearch) url sha256;
          };

          patches = [
          ];

          nativeBuildInputs = [
            dpkg
            makeWrapper
          ]

          ++ lib.optional (!stdenv.hostPlatform.isDarwin) autoPatchelfHook;

          buildInputs = [
            jre_headless
            util-linux
            zlib
          ];

          runtimeDependencies = [ zlib ];

          installPhase =
            let
              binariesToInstall = [
                "elasticsearch"
                "elasticsearch-certgen"
                "elasticsearch-certutil"
                "elasticsearch-create-enrollment-token"
                "elasticsearch-croneval"
                "elasticsearch-geoip"
                "elasticsearch-keystore"
                "elasticsearch-node"
                "elasticsearch-plugin"
                "elasticsearch-reconfigure-node"
                "elasticsearch-reset-password"
                "elasticsearch-saml-metadata"
                "elasticsearch-service-tokens"
                "elasticsearch-setup-passwords"
                "elasticsearch-shard"
                "elasticsearch-sql-cli"
                "elasticsearch-syskeygen"
                "elasticsearch-users"
              ];
            in
            #bash
            ''
              mkdir $out $out/libexec
              # remove packaged jdk 
              rm -rf usr/share/elasticsearch/jdk

              mv usr/share/elasticsearch $out/libexec/elasticsearch

              mv etc/elasticsearch/jvm.options $out/libexec/elasticsearch

              substituteInPlace $out/libexec/elasticsearch/bin/elasticsearch-env --replace \
                "ES_CLASSPATH=\"\$ES_HOME/lib/*\"" \
                "ES_CLASSPATH=\"$out/libexec/elasticsearch/lib/*\"" \
                --replace-fail \
                "source /etc/default/elasticsearch" ""

              substituteInPlace $out/libexec/elasticsearch/bin/elasticsearch-cli --replace \
                "ES_CLASSPATH=\"\$ES_CLASSPATH:\$ES_HOME/\$additional_classpath_directory/*\"" \
                "ES_CLASSPATH=\"\$ES_CLASSPATH:$out/libexec/elasticsearch/\$additional_classpath_directory/*\""

              # This shit keeps screaming in the logs
              # I could very easily add a policy like so: https://medium.com/@sairaju.atukuri123/resolving-notentitledexception-in-self-hosted-elasticsearch-64da406ff76a
              # But I'd rather remove it

              substituteInPlace $out/libexec/elasticsearch/bin/elasticsearch \
                --replace 'bin/elasticsearch-keystore' "$out/bin/elasticsearch-keystore"

              for binary in ${lib.strings.concatStringsSep " " binariesToInstall}
                do
                makeWrapper $out/libexec/elasticsearch/bin/$binary $out/bin/$binary \
                  --prefix PATH : "${
                    lib.makeBinPath [
                      util-linux
                      coreutils
                      gnugrep
                    ]
                  }"\
                  --set ES_JAVA_HOME "${jre_headless}"
                done
            '';

          passthru = {
            enableUnfree = true;
          };

          meta = with lib; {
            description = "Open Source, Distributed, RESTful Search Engine";
            sourceProvenance = with sourceTypes; [
              binaryBytecode
              binaryNativeCode
            ];
            license = licenses.elastic20;
            platforms = platforms.x86_64;
            maintainers = with maintainers; [
              apeschar
              basvandijk
            ];
          };
        }
      ) { };

    };
}
