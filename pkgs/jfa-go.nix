{
  stdenv,
  fetchzip,
  lib,
  ...
}:

let
  pname = "jfa-go";
  version = "0.5.1";
  system = "x86_64";
in
stdenv.mkDerivation rec {
  inherit pname version;

  src = fetchzip {
    url = "https://github.com/hrfee/jfa-go/releases/download/v${version}/jfa-go_${version}_Linux_${system}.zip";
    hash = "sha256-xco9H5GBMTV4vx5y/aHBpSWmiVGsZzlRIQzxurDnIRQ=";
    stripRoot = false;
  };

  buildInputs = [ ];

  installPhase = ''
    mkdir -p $out/bin
    cp -rv ./jfa-go $out/bin

    chmod +x $out/bin/jfa-go
  '';

  meta = with lib; {
    description = "Go binary for jfa-go (Jellyfin Accounts Management Software";
    homepage = "https://github.com/hrfee/jfa-go";
    license = licenses.mit;
    maintainers = with maintainers; [ fallenbagel ];
    platforms = platforms.linux;
  };
}
