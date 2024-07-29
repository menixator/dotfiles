{pkgs, ...}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = copilot-lua;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          require("copilot").setup({
            copilot_node_command = '${pkgs.nodejs}/bin/node',
            suggestion = { enabled = false },
            panel = { enabled = false },
          })
        '';
    }
    {
      plugin = copilot-cmp;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          require("copilot_cmp").setup()
        '';
    }
  ];
}
