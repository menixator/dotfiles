{pkgs, ...}: {
  # TODO: nitpicky stuff but there might be a poissibilty that the lsp might
  # attach to a server with a different version if one is already running.
  programs.nixvim.plugins.rustaceanvim = {
    enable = true;
    rustAnalyzerPackage = null;
    settings = {
      server = {
        cmd = [
          "rust-analyzer"
        ];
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
}
