{
  inputs,
  self,
  withSystem,
  ...
}:
{
  _module.args.mkHome =
    {
      system ? "x86_64-linux",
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
      inputs.home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        extraSpecialArgs = {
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
          inputs.private.nixosModules.hush
          inputs.sops.homeManagerModules.sops
          inputs.nix-index-database.homeModules.nix-index
          inputs.nixvim.homeModules.nixvim
          self.modules.homeManager.less-colors

          self.aspects.home.nvim.base

          self.aspects.home.common.base
        ]
        ++ modules;
      }
    );
}
