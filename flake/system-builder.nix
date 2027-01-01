{
  inputs,
  self,
  withSystem,
  ...
}:
{
  _module.args.mkSystem =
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
        kit,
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
