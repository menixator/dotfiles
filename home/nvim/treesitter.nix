{ pkgs, ... }:
let
  # The queries have to be in a queries/{langname} folder!
  #example of adding your own grammar:
  treesitter-nu-grammar = pkgs.tree-sitter.buildGrammar {
    language = "nu";
    version = "0.0.0+rev=0e6c59c4";
    src = pkgs.fetchFromGitHub {
      owner = "nushell";
      repo = "tree-sitter-nu";
      rev = "0e6c59c46db3c246eaf86ce5b325da1247e971a5";
      hash = "sha256-qGKQTdMrxhsMSSY7ghFkc/32O6Fhps9b9oG1wo0m1NA=";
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
        hash = "sha256-ofFBxW4p7rZFZm9w5cyA0semYLJWFu9emv8bfTfAFok=";
      };
      meta.homepage = "https://gitlab.com/joncoole/tree-sitter-nginx";
    }).overrideAttrs
      (drv: {
        fixupPhase = drv.buildPhase + ''
          mkdir -p $out/queries/nginx
          mv $out/queries/*.scm $out/queries/nginx/
        '';
      });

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
      grammarPackages = pkgs.vimPlugins.nvim-treesitter.passthru.allGrammars ++ [
        treesitter-nu-grammar
        treesitter-nginx-grammar
        treesitter-vrl-grammar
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

        parser_config.vrl = {
          install_info = {
            url = "${treesitter-vrl-grammar}", -- local path or git repo
            files = {"src/parser.c"}, -- note that some parsers also require src/scanner.c or src/scanner.cc
            -- optional entries:
            --  branch = "main", -- default branch in case of git repo if different from master
            -- generate_requires_npm = false, -- if stand-alone parser without npm dependencies
            -- requires_generate_from_grammar = false, -- if folder contains pre-generated src/parser.c
            branch = "main";
          },
          filetype = "vrl", -- if filetype does not match the parser name
        }
      end
    '';

  programs.nixvim.extraPlugins = [
    treesitter-nu-grammar
    treesitter-nginx-grammar
    treesitter-vrl-grammar
  ];

}
