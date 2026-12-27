{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) json-to-nix;
      };
      packages.json-to-nix = pkgs.callPackage (
        {
          stdenv,
          lib,
          nushell-wrapped,
          nixfmt,
          makeWrapper,
        }:
        let
          # FIXME: filter this fileset
          src = ./src;
        in
        stdenv.mkDerivation {
          pname = "json-to-nix";
          version = "0.1";
          inherit src;
          buildInputs = [
            nixfmt
            nushell-wrapped
          ];
          nativeBuildInputs = [ makeWrapper ];
          installPhase = ''
            mkdir -p $out/bin
            mkdir -p $out/libexec/
            cp  json-to-nix $out/libexec/json-to-nix
            chmod +x $out/libexec/json-to-nix

            makeWrapper $out/libexec/json-to-nix $out/bin/json-to-nix \
              --prefix PATH : ${
                lib.makeBinPath [
                  nushell-wrapped
                  nixfmt
                ]
              }
          '';
        }
      ) { };

    };
}
