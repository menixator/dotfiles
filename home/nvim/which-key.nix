{pkgs, ...}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = which-key-nvim;
      type = "lua";
      config =
        /*
        lua
        */
        ''
           vim.o.timeout = true
           vim.o.timeoutlen = 300
          local wk = require("which-key")
          wk.register({}, {})

        '';
    }
  ];
}
