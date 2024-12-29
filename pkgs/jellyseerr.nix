{
  lib,
  stdenv,
  fetchFromGitHub,
  pnpm,
  makeWrapper,
  node-pre-gyp,
  nodejs,
  python3,
  sqlite,
}:

stdenv.mkDerivation (finalAttrs: rec {
  pname = "jellyseerr";
  version = "2.2.0";

  src = fetchFromGitHub {
    owner = "Fallenbagel";
    repo = "jellyseerr";
    rev = "v${version}";
    hash = "sha256-VAFb65pPPuKqpkl+gX75SiGzpaa9vBiK0qlRA+midX0=";
  };

  pnpmDeps = pnpm.fetchDeps {
    inherit (finalAttrs) pname version src;
    hash = "sha256-1r2+aeRb6zdpqqimufibVRjeAdvwHL0GiQSu5pHBh+U=";
  };

  nativeBuildInputs = [
    nodejs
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
    export CPPFLAGS="-I${nodejs}/include/node"
    pushd node_modules/sqlite3
    node-pre-gyp install --prefer-offline --build-from-source --nodedir=${nodejs}/include/node --sqlite=${sqlite.dev}
    rm -r build-tmp-napi-v6
    popd
    pushd node_modules/bcrypt
    node-pre-gyp install --prefer-offline --build-from-source --nodedir=${nodejs}/include/node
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
    makeWrapper '${nodejs}/bin/node' "$out/bin/jellyseerr" \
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
