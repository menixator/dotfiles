{
  flake.aspects.home.nvim.treesitter =
    { pkgs, config, ... }:
    let
      # The queries have to be in a queries/{langname} folder!
      #example of adding your own grammar:

      treesitter-vrl-grammar =
        (pkgs.tree-sitter.buildGrammar {
          language = "vrl";
          version = "0.0.0+rev=274b3ce6";
          src = pkgs.fetchFromGitHub {
            owner = "belltoy";
            repo = "tree-sitter-vrl";
            rev = "274b3ce63f72aa8ffea18e7fc280d3062d28f0ba";
            hash = "sha256-R+wuG8UkvGA11uTiiUAdzzgjRv1ik4W+qh3YwIREUd4=";
          };
          meta.homepage = "https://gitlab.com/belltoy/tree-sitter-vrl";
        }).overrideAttrs
          (drv: {
            fixupPhase = drv.buildPhase + ''
              mkdir -p $out/queries/vrl
              mv $out/queries/*.scm $out/queries/vrl/
            '';
          });

    in
    #treesitter-nu-grammar = pkgs.tree-sitter-grammars.tree-sitter-nu;
    {

      programs.nixvim.plugins = {
        treesitter = {
          enable = true;
          settings = {
            indent.enable = true;
            highlight.enable = true;
            incremental_selection = {
              enable = true;
              keymaps = {
                init_selection = false;
                node_decremental = "grm";
                node_incremental = "grn";
                scope_incremental = "grc";
              };
            };
          };
          languageRegister.nginx = "nginx";
          languageRegister.vrl = "vrl";

          grammarPackages = config.programs.nixvim.plugins.treesitter.package.allGrammars ++ [
            #treesitter-nginx-grammar
            treesitter-vrl-grammar
          ];
        };
      };

      programs.nixvim.extraPlugins = [
        #treesitter-nginx-grammar
        treesitter-vrl-grammar
      ];

    };
}
