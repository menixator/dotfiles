{
  stdenv,
  fetchFromGitHub,
  ...
}:
stdenv.mkDerivation {
  pname = "topiary-nushell";

  version = "0.0.0+rev=353e3539";

  src = fetchFromGitHub {
    owner = "blindfs";
    repo = "topiary-nushell";
    rev = "353e35397e06a8bebf518aa9f3450faad2674b94";
    hash = "sha256-1M8DYNwbIkVhN217ZpJEKvgZDtaguYh4UlQCXuY5oAs=";
  };
  installPhase = ''
    mkdir $out
    mv languages/nu.scm  $out/
  '';
}
