_: {
  nixpkgs.overlays = [
    (_final: prev: {
      ulogd = prev.ulogd.overrideAttrs (prevAttrs: {
        buildInputs = (prevAttrs.buildInputs or [ ]) ++ [ prev.jansson ];
        configureFlags = (prevAttrs.configureFlags or [ ]) ++ [ "--enable-json" ];
      });
    })
  ];
}
