{
  flake.aspects.home.nvim.nixd = _: {
    programs.nixvim.plugins.lsp.servers.nixd = {
      # Nix LS
      enable = true;

      settings = {
        nixpkgs.expr = "import (builtins.getFlake(toString ./.)).inputs.nixpkgs { }";
        options = {
          nixos.expr = "let flake = builtins.getFlake(toString ./.); in flake.nixosConfigurations.mizora.options";
          home-manager.expr = ''let flake = builtins.getFlake(toString ./.); in flake.homeConfigurations."menixator@mizora".options'';
          nixvim.expr = ''let flake = builtins.getFlake(toString ./.); in flake.homeConfigurations."menixator@mizora".options.programs.nixvim.type.getSubOptions []'';
        };
        diagnostic = {
          # Suppress noisy warnings
          suppress = [
            "sema-escaping-with"
            "var-bind-to-this"
          ];
        };
      };
    };
  };
}
