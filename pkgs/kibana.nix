{ enableUnfree ? true
, lib
, stdenv
, makeWrapper
, fetchurl
, nodejs_18
, coreutils
, which
,
}:

let elkVersion = "8.12.0";
in

let
  nodejs = nodejs_18;
  inherit (builtins) elemAt;
  info = lib.splitString "-" stdenv.hostPlatform.system;
  arch = elemAt info 0;
  plat = elemAt info 1;
  hashes =
    {
      x86_64-linux = "sha512-KGyycnTC8K5g/FCl5SUqVNXBQZF7jWsi+JJykJl1aZizcFiGhzZetubb2paUfYFOpKiLwdG2SCNOoJRZOcsGWw==";
    };

in
stdenv.mkDerivation rec {
  pname = "kibana";
  version = elkVersion;

  src = fetchurl {
    url = "https://artifacts.elastic.co/downloads/kibana/${pname}-${version}-${plat}-${arch}.tar.gz";
    hash = hashes.${stdenv.hostPlatform.system} or (throw "Unknown architecture");
  };

  patches = [
    # Kibana specifies it specifically needs nodejs 10.15.2 but nodejs in nixpkgs is at 10.15.3.
    # The <nixpkgs/nixos/tests/elk.nix> test succeeds with this newer version so lets just
    # disable the version check.
  ];

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p $out/libexec/kibana $out/bin
    mv * $out/libexec/kibana/
    rm -r $out/libexec/kibana/node
    makeWrapper $out/libexec/kibana/bin/kibana $out/bin/kibana \
      --prefix PATH : "${lib.makeBinPath [ nodejs coreutils which ]}"
    makeWrapper $out/libexec/kibana/bin/kibana-keystore $out/bin/kibana-keystore \
      --prefix PATH : "${lib.makeBinPath [ nodejs coreutils which ]}"

    makeWrapper $out/libexec/kibana/bin/kibana-verification-code $out/bin/kibana-verification-code \
      --prefix PATH : "${lib.makeBinPath [ nodejs coreutils which ]}"

    sed -i 's@NODE=.*@NODE=${nodejs}/bin/node@' $out/libexec/kibana/bin/*

    sed -i 's@--openssl-legacy-provider@# --openssl-legacy-provider \#removed by derivation@' $out/libexec/kibana/config/node.options

    # Kibana prioritizes this directory if it exists for some fucking reason
    rm -rf $out/libexec/kibana/data
  '';

  meta = with lib; {
    description = "Visualize logs and time-stamped data";
    homepage = "http://www.elasticsearch.org/overview/kibana";
    license = licenses.elastic20;
    maintainers = with maintainers; [ offline basvandijk ];
    platforms = with platforms; unix;
  };
}
