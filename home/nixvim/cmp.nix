{
  nixvim,
  pkgs,
  ...
}: let
  lua' = nixvim.lib.${pkgs.system}.helpers;
in {
  programs.nixvim.plugins.lspkind = {
    enable = true;
    cmp = {
      enable = true;

      menu = {
        buffer = "[buf]";
        nvim_lsp = "[lsp]";
        path = "[path]";
        luasnip = "[snip]";
      };
    };

    extraOptions = {
      with_text = true;
    };
  };

  programs.nixvim.plugins.luasnip.enable = true;

  programs.nixvim.plugins.cmp = {
    enable = true;
    autoEnableSources = true;
    settings = {
      mapping =
        lua'.mkRaw
        /*
        lua
        */
        ''
          cmp.mapping.preset.insert({
              ['<C-b>'] = cmp.mapping.scroll_docs(-4),
              ['<C-f>'] = cmp.mapping.scroll_docs(4),
              ['<C-Space>'] = cmp.mapping.complete(),
              ['<C-e>'] = cmp.mapping.abort(),
              ['<CR>'] = cmp.mapping.confirm({ select = true }),
              })
        '';

      snippet.expand =
        /*
        lua
        */
        ''
          (function (args)
            require('luasnip').lsp_expand(args.body)
          end)
        '';
      sources = [
        {
          name = "nvim_lsp";
        }
        {
          name = "luasnip";
        }
        {
          name = "path";
        }
        {
          name = "buffer";
        }
      ];
    };
  };
}
