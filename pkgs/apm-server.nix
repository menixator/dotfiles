{
  buildGoModule,
  fetchFromGitHub,
  go,
  ...
}:
(buildGoModule.override { inherit go; }) (finalAttrs: {
  pname = "apm-server";
  version = "9.0.7";

  src = fetchFromGitHub {
    owner = "elastic";
    repo = finalAttrs.pname;
    rev = "v${finalAttrs.version}";
    hash = "sha256-ZS2d+6AS9TeDQ1ErBdM8+OfU/K1U12QmfH98jMIiUS8";
  };
  subPackages = [
    "cmd/apm-server"
  ];

  vendorHash = "sha256-7suo6OdUDYWDdF1FNZgnDAhjj071tef5MLqnbJe3PkU";
})
