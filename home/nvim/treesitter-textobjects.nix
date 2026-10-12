{ nixvim, ... }:
let
  lua' = nixvim.lib.nixvim;
in
{
  # FIXME: these will be broken in the next nivim update (25.11)
  # alternative plugin
  # https://github.com/RRethy/nvim-treesitter-textsubjects
  # how the plugin uses repeat (works for moving) but could be reused for selection
  # https://github.com/nvim-treesitter/nvim-treesitter-textobjects/pull/52/files
  programs.nixvim = {
    plugins.treesitter-textobjects = {
      enable = true;

      settings = {
        select = {
          lookahead = true;
        };

        move = {
          set_jumps = true;
        };
      };
    };

    keymaps = [
      {
        mode = [
          "x"
          "o"
        ];
        key = "af";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@function.outer", "textobjects") end'';
        options.desc = "Select around function";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "if";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@function.inner", "textobjects") end'';
        options.desc = "Select inside function";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "aC";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@class.outer", "textobjects") end'';
        options.desc = "Select around class";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "iC";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@class.inner", "textobjects") end'';
        options.desc = "Select inside class";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "ac";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@conditional.outer", "textobjects") end'';
        options.desc = "Select around conditional";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "ic";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@conditional.inner", "textobjects") end'';
        options.desc = "Select inside conditional";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "ab";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@block.outer", "textobjects") end'';
        options.desc = "Select around block";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "ib";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@block.inner", "textobjects") end'';
        options.desc = "Select inside block";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "al";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@loop.outer", "textobjects") end'';
        options.desc = "Select around loop";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "il";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@loop.inner", "textobjects") end'';
        options.desc = "Select inside loop";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "is";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@statement.inner", "textobjects") end'';
        options.desc = "Select inside statement";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "as";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@statement.outer", "textobjects") end'';
        options.desc = "Select around statement";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "ad";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@comment.outer", "textobjects") end'';
        options.desc = "Select around comment";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "am";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@call.outer", "textobjects") end'';
        options.desc = "Select around call";
      }
      {
        mode = [
          "x"
          "o"
        ];
        key = "im";
        action = lua'.mkRaw ''function() require("nvim-treesitter-textobjects.select").select_textobject("@call.inner", "textobjects") end'';
        options.desc = "Select inside call";
      }
    ];
  };

}
