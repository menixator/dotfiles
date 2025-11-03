{
  stdenv,
  lib,
  nushellWrapped,
  nixfmt-rfc-style,
  makeWrapper,
}:
let
  src = ./src;
in
stdenv.mkDerivation {
  pname = "json-to-nix";
  version = "0.1";
  inherit src;
  buildInputs = [
    nixfmt-rfc-style
    nushellWrapped
  ];
  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    mkdir -p $out/bin
    mkdir -p $out/libexec/
    cp  json-to-nix $out/libexec/json-to-nix
    chmod +x $out/libexec/json-to-nix

    makeWrapper $out/libexec/json-to-nix $out/bin/json-to-nix \
      --prefix PATH : ${
        lib.makeBinPath [
          nushellWrapped
          nixfmt-rfc-style
        ]
      }
  '';
}
