{ nixvim, ... }:

let
  lua' = nixvim.lib.nixvim;
in
{
  programs.nixvim.plugins.diffview.enable = true;

  programs.nixvim.highlightOverride.DiffDelete = {
    fg = "#565f89";
  };
  # use the diagonal box drawing character to as a diff fill char
  programs.nixvim.opts.fillchars = lua'.mkRaw ''vim.opt.fillchars + "diff:╱"'';

}
