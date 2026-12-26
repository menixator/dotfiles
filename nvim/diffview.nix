{
  flake.aspects.home.nvim.diffview =
    { inputs, ... }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
    in
    {
      programs.nixvim.plugins.diffview.enable = true;

      programs.nixvim.highlightOverride.DiffDelete = {
        fg = "#565f89";
      };
      # use the diagonal box drawing character to as a diff fill char
      programs.nixvim.opts.fillchars = nixvim.mkRaw ''vim.opt.fillchars + "diff:╱"'';

    };
}
