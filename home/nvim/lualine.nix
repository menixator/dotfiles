{
  pkgs,
  lib,
  nixvim,
  ...
}:
let
  lua' = nixvim.lib.${pkgs.system}.helpers;
in
{
  programs.nixvim.plugins.lualine = {
    enable = true;
    settings = {
      options.icons_enabled = true;
      options.theme =
        lua'.mkRaw
          # lua
          ''
            (function()
              local config = require("tokyonight.config")
              local colors = require("tokyonight.colors").setup(config)

              local tokyostorm = {}

              tokyostorm.normal = {
                a = { bg = colors.blue, fg = colors.black },
                b = { bg = colors.fg_gutter, fg = colors.fg_sidebar },
                c = { bg = colors.bg_statusline, fg = colors.fg_sidebar },
              }

              tokyostorm.insert = {
                a = { bg = colors.blue, fg = colors.black },
                b = { bg = colors.fg_gutter },
              }

              tokyostorm.command = {
                a = { bg = colors.blue, fg = colors.black },
                b = { bg = colors.fg_gutter },
              }

              tokyostorm.visual = {
                a = { bg = colors.blue, fg = colors.black },
                b = { bg = colors.fg_gutter },
              }

              tokyostorm.replace = {
                a = { bg = colors.blue, fg = colors.black },
                b = { bg = colors.fg_gutter },
              }

              tokyostorm.inactive = {
                a = { bg = colors.bg_statusline, fg = colors.blue },
                b = { bg = colors.bg_statusline, fg = colors.fg_gutter, gui = "bold" },
                c = { bg = colors.bg_statusline, fg = colors.fg_gutter },
              }
              return tokyostorm
            end)()
          '';

      options.component_separators = {
        left = "";
        right = " ";
      };

      options.section_separators = {
        left = " ";
        right = " ";
      };
      sections = {
        lualine_a = [ "mode" ];
        lualine_b = [ "branch" ];
        lualine_c = [
          {
            name = "filename";
            extraConfig = {
              file_status = true;
              path = 1;
            };
          }
        ];
        lualine_x = [ "" ];
        lualine_y = [
          "encoding"
          "fileformat"
          "filetype"
        ];
        lualine_z = [ "location" ];
      };
      options.globalstatus = true;
    };
  };
}
