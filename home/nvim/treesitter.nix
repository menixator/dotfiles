{ pkgs, ... }:
let
  # example of adding your own grammar:
  # treesitter-nu-grammar = pkgs.tree-sitter.buildGrammar {
  #  language = "nu";
  #  version = "0.0.0+rev=a5851327";
  #  src = pkgs.fetchFromGitHub {
  #    owner = "nushell";
  #    repo = "tree-sitter-nu";
  #    rev = "a58513279e98dc3ff9ed149e3b4310cbb7e11068";
  #    hash = "sha256-LCY/DM0GqWpJJgwjZEPOadEElrFc+nsKX2eSqBTidwM=";
  #  };
  #  meta.homepage = "https://github.com/nushell/tree-sitter-nu";
  #};
  treesitter-nu-grammar = pkgs.tree-sitter-grammars.tree-sitter-nu;
in
{

  programs.nixvim.plugins = {
    treesitter = {
      enable = true;
      indent = true;
      grammarPackages = pkgs.vimPlugins.nvim-treesitter.passthru.allGrammars ++ [ treesitter-nu-grammar ];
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
      end
    '';

  programs.nixvim.extraPlugins = [ treesitter-nu-grammar ];

}
