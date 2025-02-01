{
  lib,
  stdenv,
  fetchFromGitHub,
  makeWrapper,
  node-pre-gyp,
  nodejs_22,
  python3,
  sqlite,
  pkgs ? import <nixpkgs> { },
}:
let
  version = "9.15.2";
  hash = "sha256-AiMJuzE1kUK2W/qIngQG0u69Ws//ykfmlErPKdnWpms=";
  nodejs = pkgs.nodejs_22;
  pnpm = pkgs.callPackage (import "${pkgs.path}/pkgs/development/tools/pnpm/generic.nix") {
    inherit version hash nodejs;
  };
in
stdenv.mkDerivation (finalAttrs: rec {
  pname = "jellyseerr";
  version = "2.3.0";

  src = fetchFromGitHub {
    owner = "Fallenbagel";
    repo = "jellyseerr";
    rev = "v${version}";
    hash = "sha256-vAMuiHcf13CDyOB0k36DXUk+i6K6h/R7dmBLJsMkzNA=";
  };

  pnpmDeps = pnpm.fetchDeps {
    inherit (finalAttrs) pname version src;
    hash = "sha256-iSzs+lMQzcFjUz4K3rYP0I6g/wVz6u49FSQuPHXbVRM=";
  };

  nativeBuildInputs = [
    nodejs_22
    makeWrapper
    pnpm.configHook
  ];

  buildInputs = [
    node-pre-gyp
    python3
    sqlite
  ];

  buildPhase = ''
    runHook preBuild
    (
      pnpm build
    )
    runHook postBuild
  '';

  postBuild = ''
    export CPPFLAGS="-I${nodejs_22}/include/node"
    pushd node_modules/sqlite3
    node-pre-gyp install --prefer-offline --build-from-source --nodedir=${nodejs_22}/include/node --sqlite=${sqlite.dev}
    rm -r build-tmp-napi-v6
    popd
    pushd node_modules/bcrypt
    node-pre-gyp install --prefer-offline --build-from-source --nodedir=${nodejs_22}/include/node
    popd
  '';

  installPhase = ''
    runHook preInstall
    shopt -s dotglob
    mkdir -p $out/{bin,libexec/${pname}}
    mv node_modules $out/libexec/${pname}/node_modules
    mv * $out/libexec/${pname}
    runHook postInstall
  '';

  postInstall = ''
    makeWrapper '${nodejs_22}/bin/node' "$out/bin/jellyseerr" \
      --add-flags "$out/libexec/jellyseerr/dist/index.js" \
      --set NODE_ENV production
  '';

  doDist = false;

  passthru.updateScript = ./update.sh;

  meta = with lib; {
    description = "Fork of overseerr for jellyfin support";
    homepage = "https://github.com/Fallenbagel/jellyseerr";
    longDescription = ''
      Jellyseerr is a free and open source software application for managing
      requests for your media library. It is a fork of Overseerr built to
      bring support for Jellyfin & Emby media servers!
    '';
    license = licenses.mit;
    maintainers = with maintainers; [ camillemndn ];
    platforms = platforms.linux;
    mainProgram = "jellyseerr";
  };
})
