{ inputs, ... }: {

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
          ...
        }:
        buildGoModule rec {
          pname = "threadfin";
          version = inputs._meta.threadfin.version;

          src = inputs.threadfin;

          #proxyVendor = true;
          deleteVendor = true;
          vendorHash = "sha256-q116Yt/D7knTyy04E6Wm/ZF93APmmPhPJpDch3e/fUY=";
          #CGO_ENABLED = 1;
          #GOFLAGS = [ "-mod=mod" ];
        }
      ) { };

    };
}
