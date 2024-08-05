{...}: {
  # TODO: prevent nil-ls from starting for binary scripts using nix-shell that aren't nix
  # It has single_file_support = true by default

  programs.nixvim.plugins.lsp.servers.nil-ls = {
    # Forcefully skip installing the default nil package
    package = null;
    enable = true;
    rootDir =
      /*
      lua
      */
      ''
        function()
          local nil_ls = require("lspconfig/server_configurations/nil_ls")

          -- fetch the binary name from default config
          local binary_name = nil_ls.default_config.cmd[1];
          -- if there isnt a nil-ls in the path, then we do not launch an lsp
          if vim.fn.executable(binary_name) ~= 0 then
            return false
          end
          return nil_ls.default_config.root_dir()
        end
      '';
    extraOptions = {
      # want an lsp? create a flake and install nil-lsp
      single_file_support = false;

      # TODO: use personal alejandra for formatting
      # FIXME: this is disabled because I stopped using it
      # formatting.command = ["nixpkgs-format"];
    };
  };
}
