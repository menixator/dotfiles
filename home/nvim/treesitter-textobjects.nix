_: {
  # FIXME: these will be broken in the next nivim update (25.11)
  programs.nixvim.plugins.treesitter-textobjects = {
    enable = true;
    extraOptions = { };
    lspInterop = { };
    move = { };
    swap = { };

    select = {
      enable = true;
      lookahead = true;
      keymaps = {
        "af" = "@function.outer";
        "if" = "@function.inner";
        "aC" = "@class.outer";
        "iC" = "@class.inner";
        "ac" = "@conditional.outer";
        "ic" = "@conditional.inner";
        "ab" = "@block.outer";
        "ib" = "@block.inner";
        "al" = "@loop.outer";
        "il" = "@loop.inner";
        "is" = "@statement.inner";
        "as" = "@statement.outer";
        "ad" = "@comment.outer";
        "am" = "@call.outer";
        "im" = "@call.inner";
      };

    };

  };
}
