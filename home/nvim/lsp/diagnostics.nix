{ nixvim, ... }:
let
  lua' = nixvim.lib.nixvim;
in
{
  # diagnostic reporting
  programs.nixvim.diagnostic.settings = {
    virtual_lines.only_current_line = true;
    virtual_text = false;
    severity_sort = true;
    update_in_insert = false;
    underline = false;

    signs = {
      text = lua'.utils.toRawKeys {
        "vim.diagnostic.severity.ERROR" = "";
        "vim.diagnostic.severity.WARN" = "";
        "vim.diagnostic.severity.INFO" = "";
        "vim.diagnostic.severity.HINT" = "";
      };

      linehl = lua'.utils.toRawKeys {
        "vim.diagnostic.severity.ERROR" = "DiagnosticError";
        "vim.diagnostic.severity.WARN" = "DiagnosticWarn";
        "vim.diagnostic.severity.INFO" = "DiagnosticInfo";
        "vim.diagnostic.severity.HINT" = "DiagnosticHint";
      };

      numhl = lua'.utils.toRawKeys {
        "vim.diagnostic.severity.ERROR" = "DiagnosticError";
        "vim.diagnostic.severity.WARN" = "DiagnosticWarn";
        "vim.diagnostic.severity.INFO" = "DiagnosticInfo";
        "vim.diagnostic.severity.HINT" = "DiagnosticHint";
      };
    };
  };
}
