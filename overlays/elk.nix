{
  pkgs,
  import',
  lib,
  ...
}:
{

  nixpkgs.overlays =

    [
      (final: prev: {
        kibana = pkgs.callPackage (import' /pkgs/kibana.nix) { };

        elasticsearch =

          with prev;
          let
            elasticBasePath = lib.makeBinPath [
              util-linux
              coreutils
              gnugrep
            ];
          in
          prev.elasticsearch.overrideAttrs (
            _finalAttrs: prevAttrs: {
              version = "8.12.0";
              src = fetchurl {
                url = "https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-8.12.0-linux-x86_64.tar.gz";
                hash = "sha256-B/mVC47KCFBCyjsgQ8Yg90AH0P/v/y/H2PJfQVuBPsg=";
              };
              installPhase = ''
                mkdir -p $out
                cp -R bin config lib modules plugins $out

                chmod +x $out/bin/*

                substituteInPlace $out/bin/elasticsearch \
                  --replace 'bin/elasticsearch-keystore' "$out/bin/elasticsearch-keystore"

                wrapProgram $out/bin/elasticsearch \
                  --prefix PATH : "${elasticBasePath}" \
                  --set ES_JAVA_HOME "${jre_headless}"

                wrapProgram $out/bin/elasticsearch-plugin --set JAVA_HOME "${jre_headless}"

                          substituteInPlace $out/bin/elasticsearch \
                            --replace 'bin/elasticsearch-keystore' "$out/bin/elasticsearch-keystore"

              '';

              patches = (prevAttrs.patches or [ ]) ++ [

                (final.pkgs.writeText "elasticsearch-override-env.patch"
                  # diff
                  ''
                    --- a/bin/elasticsearch-env	1970-01-01 05:00:01.000000000 +0500
                    +++ b/bin/elasticsearch-env	2024-02-01 19:50:45.271345137 +0500
                    @@ -2,8 +2,13 @@

                     set -e -o pipefail

                    +ES_HOME="''${ES_HOME:-/var/lib/elasticsearch}" 
                    +ES_JAVA_HOME="''${ES_JAVA_HOME:-${jre_headless}}" 
                    +
                     CDPATH=""

                    +
                    +
                     SCRIPT="$0"

                     # SCRIPT might be an arbitrarily deep series of symbolic links; loop until we
                  ''
                )
              ];
            }
          );

      })
    ];

}
