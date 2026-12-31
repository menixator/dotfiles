{ inputs, ... }: {

  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      overlayAttrs = {
        inherit (config.packages) apm-server;
      };
      packages.apm-server = pkgs.callPackage (
        {
          buildGoModule,
          ...
        }:
        buildGoModule (_finalAttrs: {
          pname = "apm-server";
          version = "9.0.7";

          src = inputs.apm-server;

          subPackages = [
            "cmd/apm-server"
          ];

          vendorHash = "sha256-7suo6OdUDYWDdF1FNZgnDAhjj071tef5MLqnbJe3PkU";
        })
      ) { };

    };
}
