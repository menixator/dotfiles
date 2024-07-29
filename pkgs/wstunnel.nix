{
  lib,
  pkgs,
  ...
}:
with pkgs; let
  rustPlatform = makeRustPlatform {
    cargo = rust-bin.stable."1.75.0".minimal;
    rustc = rust-bin.stable."1.75.0".minimal;
  };
in
  # TODO: use the correct version of rustc
  rustPlatform.buildRustPackage rec {
    pname = "wstunnel";
    version = "9.2.1";

    src = fetchFromGitHub {
      owner = "erebe";
      repo = pname;
      rev = "v${version}";
      sha256 = "sha256-N+p2hcNrjlG43y0hDsadyHsOB0VZg4ZV7QYChDPmXaA=";
    };

    cargoLock = {
      lockFile = "${src}/Cargo.lock";
      outputHashes = {
        "fast-socks5-0.9.1" = "sha256-FSSpJx/ikFT06u9Xbmhtg2Zh3uPTfGpAhhhAkz0oKK0=";
        "fastwebsockets-0.6.0" = "sha256-y3Z9/a59kOQnUcBS7qWkb2MlRlEIwlF/5am8Za5O7a0=";
      };
    };
    # tests require docker so disabling them
    doCheck = false;

    meta = with lib; {
      description = "Tunnel all your traffic over Websocket or HTTP2 - Bypass firewalls/DPI ";
      homepage = "https://github.com/erebe/wstunnel";
      license = licenses.bsd3;
      maintainers = [];
    };
  }
