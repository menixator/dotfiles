{
  flake.aspects.home.nvim.indent-blankline = _: {
    # TODO: check out mini.nvim's indent-blankline.
    # I very much like the minimalism
    programs.nixvim.plugins.indent-blankline = {
      enable = true;
      settings = {
        indent.char = "│";
        scope.enabled = true;
      };
    };
  };
}
