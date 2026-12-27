{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) linuwux;
      };
      packages.linuwux = pkgs.callPackage (
        {
          pkgs,
          lib,
          fetchFromGitHub,
          rust-bin,
          writeText,
        }:

        let
          src = fetchFromGitHub {
            owner = "brcly";
            repo = "linuwux-runtime";
            rev = "c98ba3b9c7f0b760bc6b52e690d90f08774e5a95";
            hash = "sha256-LSe96TqmNLRQ6pkMXZlahlv9C1R7OwbJLqAVsjWtNU0=";
          };

          toolchain = rust-bin.fromRustupToolchainFile "${src}/rust-toolchain.toml";

          rustPlatform = pkgs.makeRustPlatform {
            cargo = toolchain;
            rustc = toolchain;
          };

          launcherScript = writeText "linuwux" ''
            #!${pkgs.runtimeShell}
            set -eu
            set -f

            lib="@LINUWUX_LIBRARY@"

            if [ ! -r "$lib" ]; then
              echo "linuwux: library not found: $lib" >&2
              exit 1
            fi

            case "$lib" in
              *:*)
                echo "linuwux: library path cannot contain ':' in LD_PRELOAD" >&2
                exit 1
                ;;
            esac

            if [ "$#" -eq 0 ]; then
              echo "linuwux: no command given; use linuwux %command% in Steam" >&2
              exit 1
            fi

            preload="''${LD_PRELOAD-}"
            command_name="''${1##*/}"
            filtered=
            old_ifs=$IFS
            IFS=:

            for entry in $preload; do
              [ -n "$entry" ] || continue
              [ "$entry" = "$lib" ] && continue

              if [ "$command_name" = gamescope ]; then
                case "$entry" in
                  *gameoverlayrenderer.so*) continue ;;
                esac
              fi

              filtered="''${filtered:+$filtered:}$entry"
            done

            IFS=$old_ifs
            export LD_PRELOAD="$lib''${filtered:+:$filtered}"
            exec "$@"
          '';
        in
        rustPlatform.buildRustPackage {
          pname = "linuwux-runtime";
          version = "26.09.28.4";

          inherit src;

          cargoLock = {
            lockFile = "${src}/Cargo.lock";
          };

          cargoHash = "sha256-J3eeXYKn11KEuTvVV4DbtWHtpOYgg5qX0kmeuFJSXIc=";

          strictDeps = true;

          dontConfigure = true;

          buildPhase = ''
            runHook preBuild
            cargo xtask build
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall

            install -Dm644 target/runtime/LinUwUx.so \
              "$out/lib/LinUwUx.so"

            install -Dm755 ${launcherScript} "$out/bin/linuwux"

            substituteInPlace "$out/bin/linuwux" \
              --replace-fail '@LINUWUX_LIBRARY@' "$out/lib/LinUwUx.so"

            runHook postInstall
          '';

          meta = {
            description = "Linux compatibility runtime for Wine and Proton";
            homepage = "https://github.com/brcly/linuwux-runtime";
            license = lib.licenses.agpl3Only;
            platforms = [ "x86_64-linux" ];
            mainProgram = "linuwux";
          };
        }
      ) { };

    };
}
