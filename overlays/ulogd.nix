_: {
  nixpkgs.overlays = [
    (_final: prev: {
      ulogd = prev.ulogd.overrideAttrs (
        _finalAttrs: prevAttrs: {
          buildInputs = (prevAttrs.buildInputs or [ ]) ++ [ prev.jansson ];
          configureFlags = (prevAttrs.configureFlags or [ ]) ++ [ "--enable-json" ];
        }
      );
    })
  ];
}
