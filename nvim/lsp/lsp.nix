{
  flake.aspects.home.nvim.lsp =
    { inputs, self, ... }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
    in
    {
      imports = [
        self.aspects.home.nvim.rustaceanvim
        self.aspects.home.nvim.nil-ls
        self.aspects.home.nvim.lsp-lines
        self.aspects.home.nvim.diagnostics
        # self.aspects.home.nvim.nixd
      ];

      programs.nixvim.plugins.telescope.extensions.ui-select.enable = true;
      # TODO:
      #- SchemaStore.nvim
      programs.nixvim.plugins.lsp = {
        luaConfig.pre = ''
          do
            local Manager = require("lspconfig.manager")
            Manager.__original_try_add = Manager.try_add

            function Manager:try_add(...)
              local binary_name = self.config.cmd[1];

              if binary_name == nil then
                return
              end

              -- if there isnt a nil-ls in the path, then we do not launch an lsp
              if vim.fn.executable(binary_name) == 0 then
                return 
              end
              self.__original_try_add(self, ...)
            end
          end
        '';
        enable = true;
        # TODO: use `plugins.lsp.inlayHints` when it lands in the 24.05 branch
        # enable lsp inlay hints
        onAttach =
          # lua
          ''
            -- LSP Inlay Hints {{{
            if client.server_capabilities.inlayHintProvider and vim.lsp.inlay_hint then
              vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
            end
            -- }}}
          '';

        # silent = true is implicit
        # all the options but action get passed into options
        keymaps = {
          diagnostic = {
            "<leader>j" = {
              action = "goto_next";
              silent = true;
              desc = "lsp: Go to next diagnostic";
            };
            "<leader>k" = {
              action = "goto_prev";
              silent = true;
              desc = "lsp: Go to previous diagnostic";
            };
          };

          lspBuf = { };

          extra =
            let
              telescope = ''require("telescope.builtin")'';
            in
            [
              {
                key = "gd";
                action = nixvim.mkRaw "${telescope}.lsp_definitions";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Go to Definition";
                  buffer = true;
                };
              }
              {
                key = "K";
                action = nixvim.mkRaw "vim.lsp.buf.hover";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Hover docs";
                  buffer = true;
                };
              }
              {
                key = "gi";
                action = nixvim.mkRaw "${telescope}.lsp_implementations";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Hover docs";
                  buffer = true;
                };
              }
              {
                key = "gh";
                action = nixvim.mkRaw "vim.lsp.buf.signature_help";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Signature help";
                  buffer = true;
                };
              }
              {
                key = "gy";
                action = nixvim.mkRaw "${telescope}.lsp_type_definitions";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Type definitions";
                  buffer = true;
                };
              }
              {
                key = "gr";
                action = nixvim.mkRaw "${telescope}.lsp_references";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: References";
                  buffer = true;
                };
              }
              {
                key = "<leader>f";
                action = nixvim.mkRaw "vim.lsp.buf.format";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Format";
                  buffer = true;
                };
              }
              {
                key = "<leader>r";
                action = nixvim.mkRaw "vim.lsp.buf.rename";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Rename";
                  buffer = true;
                };
              }
              {
                key = "<leader>ca";
                action = nixvim.mkRaw "vim.lsp.buf.code_action";
                mode = [ "n" ];
                options = {
                  silent = true;
                  desc = "lsp: Code Actions";
                  buffer = true;
                };
              }
              #TODO: range_formatting and range_code_actions
            ];
        };
      };
    };
}
