{
  flake.aspects.home.nvim.nil-ls =
    _:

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
    };
}
