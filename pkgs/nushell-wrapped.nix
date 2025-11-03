{
  stdenv,
  makeWrapper,
  nushell,
  libraryPath,
}:
stdenv.mkDerivation (_attrs: {
  pname = "nushell-wrapped";
  inherit (nushell) version;
  unpackPhase = "true";
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin
    makeWrapper ${nushell}/bin/nu $out/bin/nu \
      --add-flags "-I ${libraryPath}"
  '';
})
