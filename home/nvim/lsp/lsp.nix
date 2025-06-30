{ nixvim, pkgs, ... }:
let
  lua' = nixvim.lib.${pkgs.system}.helpers;
in
{
  imports = [
    ./rustaceanvim.nix
    ./nil-ls.nix
    ./lsp-lines.nix
    ./diagnostics.nix
  ];

  programs.nixvim.plugins.telescope.extensions.ui-select.enable = true;
  # TODO:
  #- SchemaStore.nvim
  programs.nixvim.plugins.lsp = {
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
            action = lua'.mkRaw "${telescope}.lsp_definitions";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Go to Definition";
              buffer = true;
            };
          }
          {
            key = "K";
            action = lua'.mkRaw "vim.lsp.buf.hover";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Hover docs";
              buffer = true;
            };
          }
          {
            key = "gi";
            action = lua'.mkRaw "${telescope}.lsp_implementations";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Hover docs";
              buffer = true;
            };
          }
          {
            key = "gh";
            action = lua'.mkRaw "vim.lsp.buf.signature_help";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Signature help";
              buffer = true;
            };
          }
          {
            key = "gy";
            action = lua'.mkRaw "${telescope}.lsp_type_definitions";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Type definitions";
              buffer = true;
            };
          }
          {
            key = "gr";
            action = lua'.mkRaw "${telescope}.lsp_references";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: References";
              buffer = true;
            };
          }
          {
            key = "<leader>f";
            action = lua'.mkRaw "vim.lsp.buf.format";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Format";
              buffer = true;
            };
          }
          {
            key = "<leader>r";
            action = lua'.mkRaw "vim.lsp.buf.rename";
            mode = [ "n" ];
            options = {
              silent = true;
              desc = "lsp: Rename";
              buffer = true;
            };
          }
          {
            key = "<leader>ca";
            action = lua'.mkRaw "vim.lsp.buf.code_action";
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
}
