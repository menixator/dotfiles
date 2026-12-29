{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) pymedusa;
      };
      packages.pymedusa = pkgs.callPackage (
        {
          lib,
          stdenv,
          fetchFromGitHub,
          python312,
          makeWrapper,
          libarchive,
        }:
        let
          pythonEnv = python312.withPackages (
            ps: with ps; [
              cheetah3
              lxml
              distutils
            ]
          );
        in
        stdenv.mkDerivation rec {
          pname = "pymedusa";
          version = "1.0.26";

          src = fetchFromGitHub {
            owner = "pymedusa";
            repo = "medusa";
            rev = "v${version}";
            sha256 = "sha256-51UXNTPLZnfvzWYfWIXHa37aBQvSb1bNPHlM0tWBimw=";
          };

          /*
            patches = [
              ./patches/override-python-version-check.patch
            ];
          */

          dontBuild = true;
          doCheck = false;

          nativeBuildInputs = [ makeWrapper ];
          buildInputs = [
            pythonEnv
            libarchive
          ];

          installPhase = ''
            mkdir -p $out/bin $out/opt/pymedusa
            cp -R {dredd,ext,lib,medusa,themes,SickBeard.py} $out/opt/pymedusa/

            makeWrapper $out/opt/pymedusa/SickBeard.py $out/bin/pymedusa \
              --suffix PATH : ${lib.makeBinPath [ libarchive ]}
          '';

          meta = with lib; {
            description = "The most reliable stable TV fork of the great Sick-Beard to fully automate TV enjoyment with innovation";
            license = licenses.gpl3;
            homepage = "https://github.com/pymedusa/Medusa";
            maintainers = with lib.maintainers; [ fallenbagel ];
          };
        }
      ) { };

    };
}
