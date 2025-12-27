{
  lib,
  pnpm_10,
  fetchFromGitHub,
  stdenv,
  makeWrapper,
  nodejs_22,
  python3,
  sqlite,
  pkg-config,
  nix-update-script,
  node-gyp,
  pkgs,
}:
let
  nodejs = nodejs_22;
  pnpm = pnpm_10.override { inherit nodejs; };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "jellyseerr";
  version = "pre-3.0.0";
  src = fetchFromGitHub {
    owner = "Fallenbagel";
    repo = "jellyseerr";
    #tag = "v${finalAttrs.version}";
    rev = "2e6e9ad65772a37a17e511778ac0aba514157efb";
    hash = "sha256-cA5fAKmJFKvBykl/1OyDqBvOV2Ow03Uj8ryOPnrReb0=";
  };
  pnpmDeps = pnpm.fetchDeps {
    inherit (finalAttrs) pname version src;
    fetcherVersion = 1;
    hash = "sha256-YnrCai3ApCrpVRqP/TP8yqqfDF32reGMb+Q7gcXPEYg=";
  };
  buildInputs = [
    sqlite
    node-gyp
  ];
  nativeBuildInputs = [
    python3
    nodejs
    makeWrapper
    pnpm.configHook
    pkg-config
    node-gyp
  ];

  # Patch the sqlite3 package.json to add the missing binary configuration
  preBuild =
    let
      sqlite3PkgJson = pkgs.writeText "sqlite3-package.json" ''
               {
          "name": "sqlite3",
          "version": "5.1.7",
          "binary": {
            "module_name": "node_sqlite3",
            "module_path": "./lib/binding/{configuration}/{node_abi}-{platform}-{arch}",
            "host": "https://github.com/TryGhost/node-sqlite3/releases/download/"
          }
        }
      '';
    in
    ''
      export npm_config_nodedir=${nodejs}
      export npm_config_build_from_source=true
      export npm_config_sqlite=${sqlite.dev}

      # Copy the generated package.json file from the Nix store to the sqlite3 module directory.
      cp ${sqlite3PkgJson} node_modules/.pnpm/sqlite3@5.1.7/node_modules/sqlite3/package.json

      # Also try installing directly with npm instead of pnpm rebuild
      cd node_modules/.pnpm/sqlite3@5.1.7/node_modules/sqlite3
      ${node-gyp}/bin/node-gyp rebuild --sqlite=${sqlite.dev} --nodedir=${nodejs}/include/node
      cd -

      # Now attempt to rebuild bcrypt
      cd node_modules
      pnpm rebuild bcrypt
      cd ..
    '';

  buildPhase = ''
    runHook preBuild
    pnpm build
    pnpm prune --prod --ignore-scripts
    rm -rf .next/cache
    # Clean up broken symlinks left behind by `pnpm prune`
    # https://github.com/pnpm/pnpm/issues/3645
    find node_modules -xtype l -delete
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share
    cp -r -t $out/share .next node_modules dist public package.json seerr-api.yml
    runHook postInstall
  '';

  postInstall = ''
    mkdir -p $out/bin
    makeWrapper '${nodejs}/bin/node' "$out/bin/jellyseerr" \
      --add-flags "$out/share/dist/index.js" \
      --chdir "$out/share" \
      --set NODE_ENV production
  '';

  passthru.updateScript = nix-update-script { };
  meta = {
    description = "Fork of overseerr for jellyfin support";
    homepage = "https://github.com/Fallenbagel/jellyseerr";
    longDescription = ''
      Jellyseerr is a free and open source software application for managing
      requests for your media library. It is a a fork of Overseerr built to
      bring support for Jellyfin & Emby media servers!
    '';
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.camillemndn ];
    platforms = lib.platforms.linux;
    mainProgram = "jellyseerr";
  };
})
