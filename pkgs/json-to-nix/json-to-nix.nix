{
  stdenv,
  lib,
  nushell,
  nixfmt-rfc-style,
  makeWrapper,
}:
stdenv.mkDerivation {
  pname = "json-to-nix";
  version = "0.1";
  src = ./src;
  buildInputs = [
    nixfmt-rfc-style
    nushell
  ];
  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    mkdir -p $out/bin
    cp json-to-nix $out/bin/json-to-nix
    chmod +x $out/bin/json-to-nix
    wrapProgram $out/bin/json-to-nix \
      --prefix PATH : ${
        lib.makeBinPath [
          nushell
          nixfmt-rfc-style
        ]
      }
  '';
}
