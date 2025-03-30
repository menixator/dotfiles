{ nixvim, pkgs, ... }:
let
  lua' = nixvim.lib.${pkgs.system}.helpers;
in
{
  # diagnostic reporting
  programs.nixvim.extraConfigLuaPre =
    let
      config = {
        virtual_lines.only_current_line = true;
        virtual_text = false;
        severity_sort = true;
        signs = true;
        update_in_insert = false;
        underline = false;
      };
      configLua = lua'.toLuaObject config;
    in
    # lua
    ''
      vim.diagnostic.config(${configLua})


      -- Diagnostics gutter signs
      vim.fn.sign_define("DiagnosticSignError", {
        text = "",
        numhl = "DiagnosticError",
        texthl = "DiagnosticError",

      })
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

  # TODO: use this option when it lands in 24.05
  # programs.nixvim.diagnostics = {};
}
