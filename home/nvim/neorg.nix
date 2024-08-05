{
  neorg-overlay,
  pkgs,
  ...
}: {
  nixpkgs.overlays = [neorg-overlay.overlays.default];

  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = neorg;
      #requires = [ nvim-treesitter nvim-cmp ];
      type = "lua";
      config =
        /*
        lua
        */
        ''

          require("neorg").setup({
            load = {
              ["core.concealer"] = {
                config = {
                },
              },
              ["core.qol.toc"] = {},
              ["core.export.markdown"] = {},
              ["core.export"] = {},
            },
          })
        '';
    }
  ];
}
