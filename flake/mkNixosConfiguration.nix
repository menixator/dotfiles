{
  inputs,
  self,
  withSystem,
  ...
}:
let
  kit = import ../kit { inherit (inputs.nixpkgs) lib; };
in
{
  _module.args.mkNixosConfiguration =
    {
      system,
      meta ? { },
      modules ? [ ],
      extraSpecialArgs ? { },
    }:
    withSystem system (
      {
        pkgs,
        self',
        inputs',
        ...
      }:
      inputs.nixpkgs.lib.nixosSystem {
        inherit pkgs;

        specialArgs = {
          inherit
            inputs
            self
            self'
            inputs'
            kit
            ;
          inherit (inputs.private) hush;

          meta = {
            isRemote = false;
            isGraphical = true;
          }
          // meta;
        }
        // extraSpecialArgs;

        modules = [
          self.aspects.nixos.common.base
        ]
        ++ modules;
      }
    );
}
