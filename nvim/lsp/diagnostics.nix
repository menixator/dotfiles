{
  flake.aspects.home.nvim.diagnostics =
    { inputs, ... }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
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
          text = nixvim.utils.toRawKeys {
            "vim.diagnostic.severity.ERROR" = "";
            "vim.diagnostic.severity.WARN" = "";
            "vim.diagnostic.severity.INFO" = "";
            "vim.diagnostic.severity.HINT" = "";
          };

          numhl = nixvim.utils.toRawKeys {
            "vim.diagnostic.severity.ERROR" = "DiagnosticError";
            "vim.diagnostic.severity.WARN" = "DiagnosticWarn";
            "vim.diagnostic.severity.INFO" = "DiagnosticInfo";
            "vim.diagnostic.severity.HINT" = "DiagnosticHint";
          };
        };
      };
    };
}
