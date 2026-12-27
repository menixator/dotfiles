{ withSystem, ... }: {
  flake.overlays.threadfin =
    _final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { config, ... }: {
        threadfin = config.packages.threadfin;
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
        inherit (config.packages) threadfin;
      };
      packages.threadfin = pkgs.callPackage (
        {
          buildGoModule,
          fetchFromGitHub,
          ...
        }:
        buildGoModule rec {
          pname = "threadfin";
          version = "1.2.34";

          src = fetchFromGitHub {
            owner = "threadfin";
            repo = pname;
            rev = version;
            hash = "sha256-rkJOzkCcSPagt/9MFfz+XrWTOKGU/cJ6Y7dyfp4igLM=";
          };

          #proxyVendor = true;
          deleteVendor = true;
          vendorHash = "sha256-q116Yt/D7knTyy04E6Wm/ZF93APmmPhPJpDch3e/fUY=";
          #CGO_ENABLED = 1;
          GOFLAGS = [ "-mod=mod" ];
        }
      ) { };

    };
}
