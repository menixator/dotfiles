{pkgs, ...}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = lualine-nvim;
      type = "lua";
      config =
        /*
        lua
        */
        ''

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


          	require("lualine").setup({
          		options = {
          			icons_enabled = true,
          			-- theme = 'nord',
          			theme = tokyostorm,
          			component_separators = { "", "" },
          			section_separators = { "", "" },
          			disabled_filetypes = {},
          		},
          		sections = {
          			lualine_a = { "mode" },
          			lualine_b = { "branch" },
          			lualine_c = {
          				{ "filename", file_status = true, path = 1 },
          				--,"require('lsp-status').status()"
          			},
          			lualine_x = {},
          			lualine_y = { "encoding", "fileformat", "filetype" },
          			lualine_z = { "location" },
          		},
          		inactive_sections = {
          			lualine_a = {},
          			lualine_b = {},
          			lualine_c = { "filename" },
          			lualine_x = { "location" },
          			lualine_y = {},
          			lualine_z = {},
          		},
          		tabline = {},
          		extensions = {},
          	})

        '';
    }
  ];
}
