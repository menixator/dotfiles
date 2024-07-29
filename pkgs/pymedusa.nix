{
  lib,
  stdenv,
  fetchFromGitHub,
  python3,
  makeWrapper,
  libarchive,
}: let
  pythonEnv = python3.withPackages (ps: with ps; [cheetah3 lxml]);
in
  stdenv.mkDerivation rec {
    pname = "pymedusa";
    version = "1.0.19";

    src = fetchFromGitHub {
      owner = "pymedusa";
      repo = "medusa";
      rev = "v${version}";
      sha256 = "sha256-cE8IIMkt2nDeJEStdnl34/LBNJCeQb+XmH1F/CE5q5Y=";
    };

    /*
    patches = [
      ./patches/override-python-version-check.patch
    ];
    */

    dontBuild = true;
    doCheck = false;

    nativeBuildInputs = [makeWrapper];
    buildInputs = [pythonEnv libarchive];

    installPhase = ''
      mkdir -p $out/bin $out/opt/pymedusa
      cp -R {dredd,ext,lib,medusa,themes,SickBeard.py} $out/opt/pymedusa/

      makeWrapper $out/opt/pymedusa/SickBeard.py $out/bin/pymedusa \
        --suffix PATH : ${lib.makeBinPath [libarchive]}
    '';

    meta = with lib; {
      description = "The most reliable stable TV fork of the great Sick-Beard to fully automate TV enjoyment with innovation";
      license = licenses.gpl3;
      homepage = "https://github.com/pymedusa/Medusa";
      maintainers = with lib.maintainers; [fallenbagel];
    };
  }
