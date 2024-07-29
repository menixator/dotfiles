{
  config,
  lib,
  pkgs,
  tokyonight,
  ...
}: {
  programs.neovim.plugins = with pkgs.vimPlugins; [
    telescope-ui-select-nvim
    {
      plugin = telescope-nvim;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          require("telescope").load_extension("ui-select")
          local telescope = require("telescope")
          local telescope_actions = require("telescope.actions")

          local themes = require("telescope.themes")

          _G.telescope = telescope

          telescope.setup({
          	defaults = {
          		initial_mode = "insert",
          		theme = "dropdown",
          		results_title = false,

              path_display = { "truncate" },
          		sorting_strategy = "ascending",
          		layout_strategy = "center",
          		preview = true,

          		layout_config = {

          			width = function(_, max_columns, _)
          				return math.min(max_columns, 106)
          			end,

          			height = function(_, _, max_lines)
          				return math.min(max_lines, 20)
          			end,
          		},

          		border = true,
          		borderchars = {
          			prompt = { "─", "│", " ", "│", "╭", "╮", "│", "│" },
          			results = { "─", "│", "─", "│", "├", "┤", "╯", "╰" },
          			preview = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
          		},
          		mappings = {
          			i = {
          				-- Escape will exit the fuzzy finder even in insert mode
          				["<esc>"] = telescope_actions.close,
          				-- C-j and C-k to go up/down
          				["<C-j>"] = telescope_actions.move_selection_next,
          				["<C-k>"] = telescope_actions.move_selection_previous,
          			},
          			n = { ["<esc>"] = telescope_actions.close },
          		},
          	},
          })

          -- Fuzzy file finder
          local telescope_builtin = require("telescope.builtin")
          _G.telescope_builtins = telescope_builtin
          _G.telescope_builtin = telescope_builtin

          vim.keymap.set({ "n" }, "<leader><leader>", function()
          	telescope_builtin.find_files()
          end, {desc = "Telescope Find Files"} )

          -- cant map leader so using the name of the key
          vim.keymap.set({ "n" }, "<c-space>", function()
          	telescope_builtin.live_grep()
          end, {desc = "Telescope Live Grep"})

        '';
    }
  ];
}
