{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  jre_headless,
  util-linux,
  gnugrep,
  coreutils,
  autoPatchelfHook,
  zlib,
  pkgs,
}:

let
  info = lib.splitString "-" stdenv.hostPlatform.system;
  arch = lib.elemAt info 0;
  plat = lib.elemAt info 1;
  hashes = {
    x86_64-linux = "sha256-7AyuDk7Web+dQXlATn0NtcdFnKJQdaCXBaHsf2dakro=";
    x86_64-darwin = "";
    aarch64-linux = "";
    aarch64-darwin = "";
  };
in
stdenv.mkDerivation rec {
  pname = "elasticsearch";
  version = "9.1.4";

  src = fetchurl {
    url = "https://artifacts.elastic.co/downloads/elasticsearch/${pname}-${version}-${plat}-${arch}.tar.gz";
    hash = hashes.${stdenv.hostPlatform.system} or (throw "Unknown architecture");
  };

  patches = [

    (pkgs.writeText "elasticsearch-override-env.patch"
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

  postPatch = ''
    substituteInPlace bin/elasticsearch-env --replace \
      "ES_CLASSPATH=\"\$ES_HOME/lib/*\"" \
      "ES_CLASSPATH=\"$out/lib/*\""

    substituteInPlace bin/elasticsearch-cli --replace \
      "ES_CLASSPATH=\"\$ES_CLASSPATH:\$ES_HOME/\$additional_classpath_directory/*\"" \
      "ES_CLASSPATH=\"\$ES_CLASSPATH:$out/\$additional_classpath_directory/*\""
  '';

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optional (!stdenv.hostPlatform.isDarwin) autoPatchelfHook;

  buildInputs = [
    jre_headless
    util-linux
    zlib
  ];

  runtimeDependencies = [ zlib ];

  installPhase = ''
    mkdir -p $out
    # This shit keeps screaming in the logs
    # I could very easily add a policy like so: https://medium.com/@sairaju.atukuri123/resolving-notentitledexception-in-self-hosted-elasticsearch-64da406ff76a
    # But I'd rather remove it
    rm -rf modules/repository-s3

    cp -R bin config lib modules plugins $out

    chmod +x $out/bin/*

    substituteInPlace $out/bin/elasticsearch \
      --replace 'bin/elasticsearch-keystore' "$out/bin/elasticsearch-keystore"

    wrapProgram $out/bin/elasticsearch \
      --prefix PATH : "${
        lib.makeBinPath [
          util-linux
          coreutils
          gnugrep
        ]
      }" \
      --set JAVA_HOME "${jre_headless}"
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
    platforms = platforms.unix;
    maintainers = with maintainers; [
      apeschar
      basvandijk
    ];
  };
}
