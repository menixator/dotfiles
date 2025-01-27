{ pkgs, ... }:
let
  # The queries have to be in a queries/{langname} folder!
  #example of adding your own grammar:
  treesitter-nu-grammar = pkgs.tree-sitter.buildGrammar {
    language = "nu";
    version = "0.0.0+rev=082a7c7d";
    src = pkgs.fetchFromGitHub {
      owner = "nushell";
      repo = "tree-sitter-nu";
      rev = "082a7c7df7db460da6b280c9f902bf2b19a2f423";
      hash = "sha256-BUOadkcQAXqMI8qpDcPN8NwNI+LScPKl/GsGvhfUmhw=";
    };
    meta.homepage = "https://github.com/nushell/tree-sitter-nu";
  };

  treesitter-nginx-grammar =
    (pkgs.tree-sitter.buildGrammar {
      language = "nginx";
      version = "0.0.0+rev=f6d13cf";
      src = pkgs.fetchFromGitLab {
        owner = "joncoole";
        repo = "tree-sitter-nginx";
        rev = "f6d13cf6281b25f2ce342a49a41a10a0381e00f0";
        hash = "sha256-Sa7audtwH8EgrHJ5XIUKTdveZU2pDPoUq70InQ6qcKA=";
      };
      meta.homepage = "https://gitlab.com/joncoole/tree-sitter-nginx";
    }).overrideAttrs
      (drv: {
        fixupPhase =
          drv.buildPhase
          + ''
            mkdir -p $out/queries/nginx
            mv $out/queries/*.scm $out/queries/nginx/
          '';
      });

in
#treesitter-nu-grammar = pkgs.tree-sitter-grammars.tree-sitter-nu;
{

  programs.nixvim.plugins = {
    treesitter = {
      enable = true;
      settings.indent.enable = true;
      settings.highlight.enable = true;
      grammarPackages = pkgs.vimPlugins.nvim-treesitter.passthru.allGrammars ++ [
        treesitter-nu-grammar
        treesitter-nginx-grammar
      ];
    };
  };

  programs.nixvim.extraConfigLua =
    # lua
    ''
      do
        local parser_config = require "nvim-treesitter.parsers".get_parser_configs()
        parser_config.nu = {
          install_info = {
            url = "${treesitter-nu-grammar}", -- local path or git repo
            files = {"src/parser.c"}, -- note that some parsers also require src/scanner.c or src/scanner.cc
            -- optional entries:
            --  branch = "main", -- default branch in case of git repo if different from master
            -- generate_requires_npm = false, -- if stand-alone parser without npm dependencies
            -- requires_generate_from_grammar = false, -- if folder contains pre-generated src/parser.c
          },
          filetype = "nu", -- if filetype does not match the parser name
        }

        parser_config.nginx = {
          install_info = {
            url = "${treesitter-nginx-grammar}", -- local path or git repo
            files = {"src/parser.c"}, -- note that some parsers also require src/scanner.c or src/scanner.cc
            -- optional entries:
            --  branch = "main", -- default branch in case of git repo if different from master
            -- generate_requires_npm = false, -- if stand-alone parser without npm dependencies
            -- requires_generate_from_grammar = false, -- if folder contains pre-generated src/parser.c
            branch = "main";
          },
          filetype = "nginx", -- if filetype does not match the parser name
        }
      end
    '';

  programs.nixvim.extraPlugins = [
    treesitter-nu-grammar
    treesitter-nginx-grammar
  ];

}
