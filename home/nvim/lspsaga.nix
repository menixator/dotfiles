{pkgs, ...}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = lspsaga-nvim;
      type = "lua";
      config = ''
        require('lspsaga').setup({})
      '';
    }
  ];
}
