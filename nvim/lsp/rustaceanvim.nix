{
  flake.aspects.home.nvim.rustaceanvim = _: {
    # TODO: nitpicky stuff but there might be a poissibilty that the lsp might
    # attach to a server with a different version if one is already running.
    programs.nixvim.dependencies.rust-analyzer.enable = false;
    programs.nixvim.plugins.rustaceanvim = {
      enable = true;
      settings = {
        server = {
          cmd = [ "rust-analyzer" ];
          default_settings = {
            rust-analyzer = {
              check = {
                command = "clippy";
              };
              inlayHints = {
                typeHints.enable = true;
              };
            };
          };
          standalone = false;
        };
      };
    };
  };
}
