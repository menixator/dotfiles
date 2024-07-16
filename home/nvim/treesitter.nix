{ config, lib, pkgs, tokyonight, ... }: {

  programs.neovim.extraPackages = with pkgs;
    [
      # treesitter whines if there is no c-compiler available
      gcc
    ];
  programs.neovim.plugins =
    let

      treeSitterGrammarsToInstall = with pkgs.tree-sitter-grammars; [

        # latex and friends
        tree-sitter-latex
        tree-sitter-bibtex

        # c and friends
        tree-sitter-cpp
        tree-sitter-c
        tree-sitter-cmake

        tree-sitter-make

        tree-sitter-bash
        tree-sitter-fish
        # json and friends
        tree-sitter-hjson
        tree-sitter-json
        tree-sitter-json5
        tree-sitter-toml
        tree-sitter-yaml
        tree-sitter-dockerfile

        tree-sitter-nix

        tree-sitter-lua
        tree-sitter-python

        # kinda gimmicky if you ask me
        tree-sitter-http
        tree-sitter-comment
        tree-sitter-regex

        tree-sitter-html
        tree-sitter-javascript
        tree-sitter-jsdoc
        tree-sitter-graphql
        tree-sitter-typescript
        tree-sitter-tsx
        tree-sitter-css
        tree-sitter-scss

        tree-sitter-sql

        tree-sitter-c-sharp
        # go stuff
        tree-sitter-go
        tree-sitter-gomod
        tree-sitter-java

        tree-sitter-rust

        tree-sitter-markdown
        tree-sitter-markdown-inline

        tree-sitter-beancount
        tree-sitter-clojure
        tree-sitter-commonlisp
        tree-sitter-cuda
        tree-sitter-dart
        tree-sitter-devicetree
        tree-sitter-dot
        tree-sitter-elisp
        tree-sitter-elixir
        tree-sitter-elm
        tree-sitter-embedded-template
        tree-sitter-erlang
        tree-sitter-fennel
        tree-sitter-fortran
        tree-sitter-gdscript
        tree-sitter-glimmer
        tree-sitter-glsl
        tree-sitter-godot-resource
        tree-sitter-gowork
        tree-sitter-haskell
        tree-sitter-hcl
        tree-sitter-heex
        tree-sitter-janet-simple
        tree-sitter-julia
        tree-sitter-kotlin
        tree-sitter-ledger
        tree-sitter-llvm
        tree-sitter-norg
        tree-sitter-ocaml
        tree-sitter-ocaml-interface
        tree-sitter-org-nvim
        tree-sitter-perl
        tree-sitter-pgn
        tree-sitter-php
        tree-sitter-pioasm
        tree-sitter-prisma
        tree-sitter-pug
        tree-sitter-ql
        #tree-sitter-ql-dbscheme
        tree-sitter-query
        tree-sitter-r
        tree-sitter-rego
        tree-sitter-rst
        tree-sitter-ruby
        tree-sitter-scala
        tree-sitter-scheme
        tree-sitter-sparql
        tree-sitter-supercollider
        tree-sitter-surface
        tree-sitter-svelte
        tree-sitter-tiger
        tree-sitter-tlaplus
        tree-sitter-tsq
        tree-sitter-turtle
        tree-sitter-verilog
        tree-sitter-vim
        tree-sitter-vue
        tree-sitter-yang
        tree-sitter-zig
        tree-sitter-nu
      ];

      # add all treesitter grammars to neovim

    in
    with pkgs.vimPlugins;

    [
      {
        plugin = nvim-treesitter.withAllGrammars;
        #requires = with pkgs.vimPlugins; [ ];
        type = "lua";

        config =
          /*lua*/
          ''

          local tree_sitter_configs = require("nvim-treesitter.configs")

          local extra_install_dir = "/home/menixator/.cache/nvim-treesitter"

          tree_sitter_configs.setup({
          	ensure_installed = {},

            -- Automatically install missing parsers when entering buffer
            auto_install = false,
            parser_install_dir = extra_install_dir,
          	-- List of parsers to ignore installing
          	ignore_install = {},
          	highlight = {
          		-- false will disable the whole extension
          		enable = true,
          	},
          	incremental_selection = {
          		enable = true,
          	},

          	-- indent = {
          	--   enable = true
          	-- }
          	-- experimental right now

            playground = { enable = true, },

          	textobjects = {
          		select = {
          			enable = true,

          			-- Automatically jump forward to textobj, similar to targets.vim
          			lookahead = true,
          			keymaps = {
                  -- You can use the capture groups defined in textobjects.scm
                  ["af"] = "@function.outer",
                  ["if"] = "@function.inner",
                  ["ac"] = "@class.outer",
                  -- You can optionally set descriptions to the mappings (used in the desc parameter of
                  -- nvim_buf_set_keymap) which plugins like which-key display
                  ["ic"] = { query = "@class.inner", desc = "Select inner part of a class region" },
                  -- You can also use captures from other query groups like `locals.scm`
                  ["as"] = { query = "@scope", query_group = "locals", desc = "Select language scope" }
          			},
          		},
          	},
          })

          vim.opt.foldmethod = "expr"
          vim.opt.foldexpr = "nvim_treesitter#foldexpr()"
          vim.opt.runtimepath:append(extra_install_dir)

        '';
      }
      nvim-treesitter-context
      nvim-treesitter-textobjects
      playground
    ];

}
