{pkgs, ...}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = lsp_lines-nvim;
      #.overrideAttrs(_: {
      #  src = pkgs.fetchgit {
      #    url = "https://github.com/menixator/lsp_lines.nvim";
      #    rev = "edf322e878efef439e1886fd364c3f454134af6a";
      #    sha256 = "dBI91UmJMWGNxIC0SkiP9C5vqQL0ZW4IcvIsPXFvFMo=";
      #  };
      #});
      type = "lua";
      config =
        /*
        lua
        */
        ''
          require("lsp_lines").setup()

          vim.diagnostic.config({
            virtual_text = false,
          })
        '';
    }
  ];
}
