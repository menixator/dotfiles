{
  flake.aspects.home.nvim.neogit =
    { inputs', ... }:
    {
      programs.nixvim.plugins.neogit = {
        enable = true;
        package = inputs'.bleeding.legacyPackages.vimPlugins.neogit;
        settings = {
          integrations.diffview = true;
        };
      };

    };
}
