{
  perSystem = { config, pkgs, ... }: {
    overlayAttrs = {
      inherit (config.packages) ulogd;
    };

    packages.ulogd = pkgs.ulogd.overrideAttrs (prevAttrs: {
      buildInputs = (prevAttrs.buildInputs or [ ]) ++ [ pkgs.jansson ];
      configureFlags = (prevAttrs.configureFlags or [ ]) ++ [ "--enable-json" ];
    });
  };
}
