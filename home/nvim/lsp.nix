{ config, lib, pkgs, tokyonight, ... }: {

  programs.neovim.extraPackages = with pkgs; [
    rust-analyzer
    ccls
    cargo
    clippy
    # disabled cause of CVE
    # rnix-lsp
    # rust needs a linker
    # might not be needed though?
    gcc
  ];
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = nvim-lspconfig;
      type = "lua";
      config =
        /*lua*/
        ''
          	local lsp = require("lspconfig")
          	local lsp_attach = function(_, buffer_no)
          		--
          		-- vim.api.nvim_buf_set_option(buffer_no, "omnifunc", "v:lua.vim.lsp.omnifunc")
          		-- TODO: maybe set these for only this buffer? and remove them once lsp dies or something
          		local telescope_lsp = require("telescope.builtin")
          		vim.keymap.set({ "n" }, "gd", telescope_lsp.lsp_definitions, { buffer = true, desc = "Go to Definition" })
          		vim.keymap.set({ "n" }, "K", vim.lsp.buf.hover, { buffer = true, desc = "Hover Docs" })
          		vim.keymap.set({ "n" }, "gi", telescope_lsp.lsp_implementations, { buffer = true, desc="Go to Implementation" })
          		vim.keymap.set({ "n" }, "gh", vim.lsp.buf.signature_help, { buffer = true, desc="Signature Help" })
          		vim.keymap.set({ "n" }, "gy", telescope_lsp.lsp_type_definitions, { buffer = true, desc="Go to Type Definition" })
          		vim.keymap.set({ "n" }, "gr", telescope_lsp.lsp_references, { buffer = true , desc= "References" })

          		vim.keymap.set({ "n" }, "<leader>f", vim.lsp.buf.format, { buffer = true, desc="Format" })
          		--vim.keymap.set({ "v" }, "<leader>f", vim.lsp.buf.range_formatting, { buffer = true })
          		vim.keymap.set({ "n" }, "<leader>r", vim.lsp.buf.rename, { buffer = true })

          		--
          		-- Telescope lsp
          		vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { buffer = true , desc = "Code Actions"})
          		--vim.keymap.set("v", "<leader>ca", vim.lsp.buf.range_code_action, { buffer = true })
          	end

            vim.lsp.handlers["textDocument/publishDiagnostics"] = function(err, result, ctx, config)
              vim.lsp.diagnostic.on_publish_diagnostics(err, result, ctx, vim.tbl_deep_extend('force', 
                config or {},
                {
                -- Disable underline, it's very annoying
                underline = false,
                -- Enable virtual text, override spacing to 4
                virtual_text = false,
                signs = true,
                update_in_insert = false
                }
              ))

            end

            -- vim.lsp.handlers["textDocument/publishDiagnostics"] =
            --   vim.lsp.with(vim.lsp.diagnostic.on_publish_diagnostics, )

          	-- Show line diagnostics automatically in hover window
          	vim.o.updatetime = 250
          	vim.cmd([[autocmd CursorHold,CursorHoldI * lua vim.diagnostic.open_float(nil, {focus=false})]])

          	-- Setup lspconfig.
          	local capabilities = require("cmp_nvim_lsp").default_capabilities(vim.lsp.protocol.make_client_capabilities())

          	--[[
          	lsp.rust_analyzer.setup({
          		on_attach = lsp_attach,
          		-- log_level = vim.lsp.protocol.MessageType.Log,
          		settings = {
          			["rust-analyzer"] = {
                          trace = {server = "verbose", extension = true}
          			},
          		},
          		capabilities = capabilities,
          	})
            ]]

            --"--tsserver-path", "${pkgs.nodePackages.typescript}/bin/tsserver", 
          	lsp.tsserver.setup({
              cmd = { "${pkgs.nodePackages.typescript-language-server}/bin/typescript-language-server","--stdio" },

              settings = {

              },
          		on_attach = lsp_attach,
          		capabilities = capabilities,
          	})

            -- nix language server
            require('lspconfig').nil_ls.setup {
                autostart = true,
          		  on_attach = lsp_attach,
          		  capabilities = capabilities,

                cmd = { "${pkgs.nil}/bin/nil" },
                settings = {
                  ['nil'] = {
                    testSetting = 42,
                    formatting = {
                      command = { "nixpkgs-fmt" },
                    },
                  },
                },
              }

            -- nixd. wonky with flakes
            -- require'lspconfig'.nixd.setup{
            --   on_attach = lsp_attach,
            --   capabilities = capabilities,
            --   cmd = { "${pkgs.nixd}/bin/nixd" }
            -- }

          	lsp.ccls.setup({
          		on_attach = lsp_attach,
          		capabilities = capabilities,
          	})

          	-- lsp.rnix.setup({
          	-- 	on_attach = lsp_attach,
          	-- 	capabilities = capabilities,
          	-- })

          	--local lua_config = require("plugin.lsp_lua")
          	--lua_config.on_attach = lsp_attach

          	--lsp.sumneko_lua.setup(lua_config)

          	-- replace the default lsp diagnostic letters with prettier symbols
          	vim.fn.sign_define("DiagnosticSignError", {
          		text = "",
          		numhl = "DiagnosticError",
          		texthl = "DiagnosticError",

          	})
            --vim.api.nvim_set_hl(0, "DiagnosticError", { link = "" })
          	vim.fn.sign_define("DiagnosticSignWarn", {
          		text = "",
          		numhl = "DiagnosticWarn",
          		texthl = "DiagnosticWarn",
          	})

          	vim.fn.sign_define("DiagnosticSignInfo", {
          		text = "",
          		numhl = "DiagnosticInfo",
          		texthl = "DiagnosticInfo",
          	})

          	vim.fn.sign_define("DiagnosticSignHint", {
          		text = "",
          		numhl = "DiagnosticHint",
          		texthl = "DiagnosticHint",
          	})

        '';
    }
    {
      plugin = rust-tools-nvim;
      type = "lua";
      config = /*lua*/
        ''
          	require("rust-tools").setup({

          		tools = {
                autoSetHints = true,
          			inlay_hints = {
          				only_current_line = true,
          			},
          		},
          		-- all the opts to send to nvim-lspconfig
          		-- these override the defaults set by rust-tools.nvim
          		-- see https://github.com/neovim/nvim-lspconfig/blob/master/doc/server_configurations.md#rust_analyzer
          		server = {
          			-- on_attach is a callback called when the language server attachs to the buffer
          			on_attach = function(_, buffer_no) 
                  lsp_attach(nil, buffer_no)
                end,
          			settings = {
          				-- to enable rust-analyzer settings visit:
          				-- https://github.com/rust-analyzer/rust-analyzer/blob/master/docs/user/generated_config.adoc
          				["rust-analyzer"] = {
          					-- enable clippy on save
          					checkOnSave = {
          						command = "clippy",
          					},
                    assist = {
                      importGranularity  = "item",
                    }
          				},
          			},
          		},
          	})
        '';
    }
  ];

}
