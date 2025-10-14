{ nixvim, ... }:

let
  lua' = nixvim.lib.nixvim;
in
{
  # TODO: prevent nil-ls from starting for binary scripts using nix-shell that aren't nix
  # It has single_file_support = true by default

  programs.nixvim.plugins.lsp.servers.nil_ls = {
    # TODO: disable semantic highlighting. It's overriding the TODO
    # highlighting that nil has no business changing

    # Forcefully skip installing the default nil package
    package = null;
    enable = true;
    extraOptions = {
      # want an lsp? create a flake and install nil-lsp
      single_file_support = false;
      root_dir = lua'.mkRaw ''
        function(p)
          local nil_ls = require("lspconfig/configs/nil_ls")

          -- fetch the binary name from default config
          local binary_name = nil_ls.default_config.cmd[1];

          if binary_name == nil then
            binary_name = "nil"
          end

          -- if there isnt a nil-ls in the path, then we do not launch an lsp
          if not vim.fn.executable(binary_name) then
            return false
          end
          return (require("lspconfig.util").root_pattern("flake.nix"))(p)
        end
      '';

      settings = {
        nix.flake = {
          autoEvalInputs = true;
          nixpkgsInputName = "nixpkgs";
        };
      };
      # TODO: use personal alejandra for formatting
      # FIXME: this is disabled because I stopped using it
      # formatting.command = ["nixpkgs-format"];
    };
  };
}
