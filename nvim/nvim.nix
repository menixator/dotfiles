{
  flake.aspects.home.nvim.base =
    {
      inputs,
      #neovim-nightly-overlay,
      pkgs,
      self,
      ...
    }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
    in
    {
      # TODO: alt based mappings
      # TODO: https://github.com/folke/todo-comments.nvim
      # TODO: https://github.com/folke/trouble.nvim/tree/main
      imports = [
        self.aspects.home.nvim.neorg
        self.aspects.home.nvim.telescope
        self.aspects.home.nvim.indent-blankline
        self.aspects.home.nvim.lualine
        self.aspects.home.nvim.lsp
        self.aspects.home.nvim.treesitter
        self.aspects.home.nvim.treesitter-textobjects
        self.aspects.home.nvim.neogit
        self.aspects.home.nvim.diffview
        self.aspects.home.nvim.which-key
        self.aspects.home.nvim.blink
        self.aspects.home.nvim.oil
        self.aspects.home.nvim.markdown
      ];

      # TODO: implement parts of noice

      programs.nixvim = {
        enable = true;
        colorschemes.tokyonight = {
          enable = true;
          settings.style = "storm";
        };

        # missing plugins:
        #	- vim-suda
        # 	- vim-repeat
        # 	- nvim-luapad

        globals = {
          # space as map leader
          mapleader = " ";
        };

        extraConfigLuaPre =
          # lua
          ''
            -- intelligent filetype detection
            vim.cmd([[ filetype indent plugin on ]])

            -- syntax on for file types that do not have tree-sitter parsers
            vim.cmd([[ syntax on ]])

            -- set the shadafile based on cwd
            vim.opt.exrc = true
            vim.opt.secure = true
            local cache_dir = vim.fn.stdpath("data")
            local git_pattern = require("lspconfig/util").root_pattern(".git")
            local root = git_pattern(vim.fn.getcwd())

            if root == null then
              root = "root"
            else
              root = vim.fn.sha256(root)
            end

            local shada_root = cache_dir .. "/shada/"

            if vim.fn.isdirectory(shada_root) == 0 then
              vim.fn.mkdir(shada_root, "p")
            end

            local shada_location =  shada_root .. root .. ".shada"
            vim.opt.shadafile = shada_location
          '';
        opts = {
          # show relative numbers
          relativenumber = true;
          # TODO: this might be irrelevant with a status line plugin
          # show cursor position
          ruler = true;

          # hide buffer when unloading
          hidden = true;

          # always show signcolumns
          signcolumn = "yes";

          # confirm instead of failing operations
          confirm = true;

          # commandine completion
          wildmenu = true;

          # show commands on screen
          showcmd = true;

          # avoid showing message extra message when using completion
          # don't show |ins-completion-menu| messages.
          shortmess = nixvim.mkRaw ''vim.opt.shortmess + "c"'';

          # open horizontal splits below current window
          splitbelow = true;

          # avoid press <enter> to continue messages
          cmdheight = 1;

          # show a cursor line on the current line
          cursorline = true;

          # show line numbers
          number = true;

          # updating screen during macro playback
          lazyredraw = false;

          # always display the status line
          laststatus = 2;

          # never.ring.the.bell
          belloff = "all";
          visualbell = true;

          # stop certain movements going to the start of the line
          startofline = false;

          # decides the newline format.
          fileformat = "unix";

          # newline detection. prefer unix but if neovim doesn't find a unix newline,
          # it will drop down to dos.
          fileformats = "unix,dos";

          # Default fold level
          foldlevel = 100;

          # Search and Replace

          # highlight searches
          hlsearch = true;

          # incremental search
          incsearch = true;

          # shows the effects of a command incrementally, as you type.
          inccommand = "nosplit";

          # ignore case by default
          ignorecase = true;

          # case sensitive searches if uppercase letters are used
          smartcase = true;

          # turn on global by default
          gdefault = true;

          termguicolors = true;

          # quickly time out on keycodes, but not on mappings
          timeout = false;
          ttimeout = true;
          ttimeoutlen = 200;

          # Smaller updatetime for CursorHold & CursorHoldI
          updatetime = 400;

          # TODO: use $XDG_CACHE_HOME
          # TODO: disable cache for root

          undofile = true;
          undodir = nixvim.mkRaw ''vim.env.HOME .. "/.cache/nvim/undo/"'';

          backup = true;
          backupdir = nixvim.mkRaw ''vim.env.HOME .. "/.cache/nvim/backup/"'';

          swapfile = true;
          directory = nixvim.mkRaw ''vim.env.HOME .. "/.cache/nvim/swap/"'';
          backupcopy = "yes";

          # indentation related
          textwidth = 0;

          wrap = true;
          shiftwidth = 2;
          softtabstop = 2;
          expandtab = true;
          smarttab = true;
          tabstop = 2;
          # copy indentation from current line to next
          autoindent = true;
        };

        # TODO: descriptions on these

        keymaps = [
          {
            key = "jk";
            action = "<esc>";
            options = {
              desc = "Jump out of insert mode";
            };
            mode = [ "i" ];
          }
          {
            key = "Y";
            action = "y$";
            options = {
              silent = true;
              desc = "Yank till end of line";
            };
          }
          {
            key = "<leader>y";
            action = ''"+y'';
            options = {
              silent = true;
              desc = "Yank into system clipboard";
            };
          }

          # TODO: maybe change how the clipboard works? There is a way now to setup
          # neovim to paste directly from system clipboard with p
          # TODO: CLRF replacement here?
          # paste from system clipboard
          {
            key = "<leader>p";
            action = ''"+p'';
            options = {
              silent = true;
              desc = "Paste from system clipboard after";
            };
          }
          # paste from system clipboard in the previous line
          {
            key = "<leader>P";
            action = ''"+P'';
            options = {
              silent = true;
              desc = "Paste from system clipboard before";
            };
          }

          # normal and visual mode search
          # turn on very magic mode by default for forward searching
          {
            key = "/";
            action = ''/\v'';
            options = {
              desc = "Forward search";
              noremap = true;
            };
            # for normal and visual mode only
            mode = [
              "n"
              "v"
            ];
          }

          # turn on very magic mode by default for backward searching
          {
            key = "?";
            action = ''?\v'';
            options = {
              desc = "Backward search";
              noremap = true;
            };
            # for normal and visual mode only
            mode = [
              "n"
              "v"
            ];
          }

          # defaults to :edit ./ if no file is opened
          {
            key = "<leader>e";
            action =
              nixvim.mkRaw
                # lua
                ''
                  (function()
                    local current_file_path = vim.fn.expand('%:h')
                    if current_file_path == "" then
                      return vim.api.nvim_feedkeys(":edit ./", "m", true)
                    end
                    return vim.api.nvim_feedkeys(":edit " .. current_file_path .. "/", "m", true)
                  end)
                '';

            options = {
              desc = "New file next to current";
              noremap = true;
            };
            # for normal and visual mode only
            mode = [
              "n"
              "v"
            ];
          }

          # turn on very magic mode by default for backward searching
          {
            key = "<ctrl-l>";
            action = "<c-o><c-l>";
            options = {
              desc = "Clear screen from insert mode";
              noremap = true;
            };
            # for normal and visual mode only
            mode = [ "i" ];
          }
        ];

        plugins = {
          comment.enable = true;

          # TODO: maybe replace with a tree-sitter supported plugin?
          # nvim-surround
          vim-surround.enable = true;
          # TODO: maybe neogit?
          fugitive.enable = true;

          # Shows some indication of the lsp server's status when it is starting up
          # Noice has a similar component. It is flashier. But noisier too with rust-analyzer
          fidget.enable = true;
        };

        plugins.web-devicons.enable = true;
        extraPlugins = with pkgs.vimPlugins; [
          vim-suda
          vim-repeat
        ];
      };
    };
}
