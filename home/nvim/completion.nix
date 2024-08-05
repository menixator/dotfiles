{
  config,
  lib,
  pkgs,
  tokyonight,
  bleeding,
  ...
}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    cmp-nvim-lsp
    cmp-buffer
    cmp-path
    cmp-cmdline
    bleeding.legacyPackages.${pkgs.system}.vimPlugins.nvim-cmp
    cmp-nvim-lua
    # For vsnip users.
    cmp-vsnip
    vim-vsnip
    lspkind-nvim
    {
      plugin = nvim-cmp;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          vim.opt.completeopt = "menu,menuone"


          local fields_first = function(entry1, entry2)
          	local compare = require("cmp.config.compare")

          	local types = require("cmp.types")

          	local kind1 = entry1:get_kind()
          	local kind2 = entry2:get_kind()

          	if kind1 == types.lsp.CompletionItemKind.Field and kind2 ~= types.lsp.CompletionItemKind.Field then
          		return true
          	elseif kind1 ~= types.lsp.CompletionItemKind.Field and kind2 == types.lsp.CompletionItemKind.Field then
          		return false
          	end
          	return compare.kind(entry1, entry2)

          	--[[

            local kind1 = entry1:get_kind()

            kind1 = kind1 == types.lsp.CompletionItemKind.Text and 100 or kind1
            local kind2 = entry2:get_kind()

            kind2 = kind2 == types.lsp.CompletionItemKind.Text and 100 or kind2
            if kind1 ~= kind2 then
              if kind1 == types.lsp.CompletionItemKind.Snippet then
                return true
              end
              if kind2 == types.lsp.CompletionItemKind.Snippet then
                return false
              end
              local diff = kind1 - kind2
              if diff < 0 then
                return true
              elseif diff > 0 then
                return false
              end
            end
            -]]
          end

          local cmp = require("cmp")
          local lspkind = require("lspkind")

          vim.cmd([[
            " NOTE: You can use other key to expand snippet.

            " Expand
            imap <expr> <C-j>   vsnip#expandable()  ? '<Plug>(vsnip-expand)'         : '<C-j>'
            smap <expr> <C-j>   vsnip#expandable()  ? '<Plug>(vsnip-expand)'         : '<C-j>'

            " Expand or jump
            imap <expr> <C-l>   vsnip#available(1)  ? '<Plug>(vsnip-expand-or-jump)' : '<C-l>'
            smap <expr> <C-l>   vsnip#available(1)  ? '<Plug>(vsnip-expand-or-jump)' : '<C-l>'

            " Jump forward or backward
            imap <expr> <Tab>   vsnip#jumpable(1)   ? '<Plug>(vsnip-jump-next)'      : '<Tab>'
            smap <expr> <Tab>   vsnip#jumpable(1)   ? '<Plug>(vsnip-jump-next)'      : '<Tab>'
            imap <expr> <S-Tab> vsnip#jumpable(-1)  ? '<Plug>(vsnip-jump-prev)'      : '<S-Tab>'
            smap <expr> <S-Tab> vsnip#jumpable(-1)  ? '<Plug>(vsnip-jump-prev)'      : '<S-Tab>'
          ]])

          local compare = require("cmp.config.compare")
          cmp.setup({
          	preselect = cmp.PreselectMode.None,
          	formatting = {
          		format = lspkind.cmp_format({
          			with_text = true,
          			menu = {
          				buffer = "[buf]",
          				nvim_lsp = "[lsp]",
          				nvim_lua = "[nvim]",
          				path = "[path]",
          				vsnip = "[snip]",
          			},
          		}),
          	},
          	sorting = {
          		priority_weight = 2,
          		comparators = {
          			compare.offset,
          			compare.exact,
          			compare.score,
          			compare.recently_used,
          			fields_first,
          			compare.sort_text,
          			compare.length,
          			compare.order,
          		},
          	},
          	snippet = {
          		-- REQUIRED - you must specify a snippet engine
          		expand = function(args)
          			vim.fn["vsnip#anonymous"](args.body) -- For `vsnip` users.
          			-- require('luasnip').lsp_expand(args.body) -- For `luasnip` users.
          			-- require('snippy').expand_snippet(args.body) -- For `snippy` users.
          			-- vim.fn["UltiSnips#Anon"](args.body) -- For `ultisnips` users.
          		end,
          	},
          	mapping = {
          		["<C-n>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Insert }),
          		["<C-p>"] = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Insert }),
          		["<C-b>"] = cmp.mapping(cmp.mapping.scroll_docs(-4), { "i", "c" }),
          		["<C-f>"] = cmp.mapping(cmp.mapping.scroll_docs(4), { "i", "c" }),
          		["<C-Space>"] = cmp.mapping(cmp.mapping.complete(), { "i", "c" }),
          		["<C-y>"] = cmp.config.disable, -- Specify `cmp.config.disable` if you want to remove the default `<C-y>` mapping.
          		["<C-e>"] = cmp.mapping({
          			i = cmp.mapping.abort(),
          			c = cmp.mapping.close(),
          		}),
          		["<CR>"] = cmp.mapping.confirm({ select = true }), -- Accept currently selected item. Set `select` to `false` to only confirm explicitly selected items.
          	},
          	sources = cmp.config.sources(
          		{
          			{ name = "nvim_lsp" },
          			{ name = "cmp-nvim-lua" },
                -- TODO: move this to copilot and modify the config
                -- copilot
                { name = "copilot", group_index=2},
          			{ name = "vsnip" }, -- For vsnip users.
          			-- { name = 'luasnip' }, -- For luasnip users.
          			-- { name = 'ultisnips' }, -- For ultisnips users.
          			-- { name = 'snippy' }, -- For snippy users.
          		}

          		--[[,{
              { name = 'buffer' },
            }--]]
          	),
          })

          -- Use buffer source for `/` (if you enabled `native_menu`, this won't work anymore).
          cmp.setup.cmdline("/", {
          	sources = {
          		{ name = "buffer" },
          	},
          })

          -- Use cmdline & path source for ':' (if you enabled `native_menu`, this won't work anymore).
          cmp.setup.cmdline(":", {
          	sources = cmp.config.sources({
          		{ name = "path" },
          	}, {
          		{ name = "cmdline" },
          	}),
          })

        '';
    }
  ];
}
