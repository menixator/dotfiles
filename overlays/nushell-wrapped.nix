{ withSystem, self, ... }: {
  flake.overlays.nushell-wrapped =
    _final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { config, ... }: {
        nushell-wrapped = config.packages.nushell-wrapped;
      }
    );

  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) nushell-wrapped;
      };
      packages.nushell-wrapped = pkgs.callPackage (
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
      ) { libraryPath = "${self}/kit"; };

    };
}
