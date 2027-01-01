{ inputs, ... }: {

  perSystem =
    {
      pkgs,
      ...
    }:
    {
      _module.args.kit = import ../kit {
        inherit (inputs.nixpkgs) lib;
        inherit pkgs;
      };
    };
}
