{
  config,
  lib,
  pkgs,
  tokyonight,
  ...
}: {
  imports = [
    ./nvim-web-devicons.nix
    ./treesitter.nix
    ./lsp-lines-nvim.nix
    #./lspsaga.nix
    ./which-key.nix
    ./telescope.nix
    ./completion.nix
    ./lsp.nix
    ./indent.nix
    ./lualine.nix
    ./noice.nix
    ./copilot.nix
  ];

  programs.neovim.plugins = with pkgs.vimPlugins; [
    {
      plugin = comment-nvim;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          require("Comment").setup()
        '';
    }
    {
      plugin = tokyonight-nvim;
      type = "lua";
      config =
        /*
        lua
        */
        ''
          vim.cmd[[ colorscheme tokyonight ]]
        '';
    }
    suda-vim
    vim-repeat
    vim-surround
    vim-fugitive
    plenary-nvim
    {
      plugin = nvim-luapad;
    }
    # handled by noice
    #{
    #  type = "lua";
    #  plugin = fidget-nvim;
    #  config = /*lua*/''
    #    require('fidget').setup({})
    #  '';
    #}
    {
      plugin = neorg;
      #requires = [ nvim-treesitter nvim-cmp ];
      type = "lua";
      config =
        /*
        lua
        */
        ''

          require("neorg").setup({
            load = {
              ["core.concealer"] = {
                config = {
                },
              },
              ["core.completion"] = {
                config = {
                  engine = "nvim-cmp", -- We current support nvim-compe and nvim-cmp only
                },
              },
              ["core.qol.toc"] = {},
              ["core.export.markdown"] = {},
              ["core.export"] = {},
            },
          })
        '';
    }
  ];

  programs.neovim.extraLuaConfig =
    /*
    lua
    */
    ''
      -- use space as the leader
      vim.g.mapleader = " ";
      --  Normalization
      -----------------------------------------------------------------
      -- dont behave like vi
      vim.opt.compatible = false

      -- backspace like a normal editor
      vim.opt.backspace = "indent,eol,start"

      -- not sure why I have this set, but I think it was because
      -- neovim choked on binary files and dies
      -- TODO: find why I have this lol
      vim.opt.binary = false

      -- Keybindings
      --
      -----------------------------------------------------------------
      -- Y will yank till the end of the line
      vim.cmd([[map Y y$]])

      --  paste from the system clipboard
      vim.cmd([[map <leader>p "+p]])
      vim.cmd([[map <leader>P "+P]])

      -- cut into the system clipboard
      vim.cmd([[map <leader>d "+d]])
      vim.cmd([[map <leader>D "+D]])

      -- copy to the system clipboard
      vim.cmd([[map <leader>y "+y]])
      vim.cmd([[map <leader>Y "+Y]])


      -- always turn on very magic mode
      vim.cmd([[nnoremap / /\v]])
      vim.cmd([[vnoremap / /\v]])
      vim.cmd([[nnoremap ? ?\v]])
      vim.cmd([[vnoremap ? ?\v]])


      -- <leader>e to :edit ./ if no file is opened
      -- <leader>e to :edit expand("%:h") + / if file is opened

      vim.keymap.set({ "n" }, "<leader>e", function()
        local current_file_path = vim.fn.expand('%:h')
        if current_file_path == "" then
          return vim.api.nvim_feedkeys(":edit ./", "m", true)
        end
        return vim.api.nvim_feedkeys(":edit " .. current_file_path .. "/", "m", true)
      end, {  noremap = true })


      local outfile =  "/tmp/nvim.log"

      _G.println = function(value)
        local fp = io.open(outfile, "a")
        local str = os.date("%H:%M:%S: ") .. vim.json.encode(value) .. "\n"
        fp:write(str)
        fp:close()

      end

      -- Clear highlights, resync syntax and centers
      -- TODO: after treesitter is used, we probably wont have to sync syntax
      vim.cmd([[nnoremap <c-l> :silent nohl<cr><c-l>:silent syntax sync fromstart<cr>zz]])

      -- TODO: don't think this works. this is supposed to be a mapping
      -- to do the above in insert mode
      vim.cmd([[inoremap <c-l> <c-o>:silent nohl<cr><c-o><c-l>]])

      -- disable escape
      --TODO: temporary
      --vim.cmd([[inoremap <Esc>   <NOP>]])
      -- disabling esc breaks block mode, i think
      -- vim.cmd[[vnoremap <Esc>   <NOP>]]

      -- fuck arrow keys
      vim.cmd([[inoremap <Left>  <NOP>]])
      vim.cmd([[inoremap <Right> <NOP>]])
      vim.cmd([[inoremap <Up>    <NOP>]])
      vim.cmd([[inoremap <Down>  <NOP>]])
      vim.cmd([[nnoremap <Left>  <NOP>]])
      vim.cmd([[nnoremap <Right> <NOP>]])
      vim.cmd([[nnoremap <Up>    <NOP>]])
      vim.cmd([[nnoremap <Down>  <NOP>]])

      -- jump out of insert mode
      vim.cmd([[inoremap jk <esc>]])
      vim.cmd([[nnoremap <C-/> :silent Commentary<CR>]])
      vim.cmd([[inoremap <C-/> :silent Commentary<CR>]])

      -- TODO: CTRL-: doesnt work
      -- vim.cmd [[nnoremap <C-:> :lua ]]
      --
      vim.cmd([[nnoremap <leader>l :lua ]])

      -- UI and QoL features
      -----------------------------------------------------------------
      -- turn on relative numbering
      vim.opt.relativenumber = true

      -- display cursor position
      vim.opt.ruler = true

      -- always show signcolumns
      vim.opt.signcolumn = "yes"

      -- hide buffer when unloading
      vim.opt.hidden = true

      -- confirm instead of failing operations
      vim.opt.confirm = true

      -- commandine completion
      vim.opt.wildmenu = true

      -- show commands on screen
      vim.opt.showcmd = true

      -- avoid showing message extra message when using completion
      -- don't show |ins-completion-menu| messages.
      vim.opt.shortmess = vim.opt.shortmess + "c"

      -- open horizontal splits below current window
      vim.opt.splitbelow = true

      -- TODO: vertical splits?

      -- avoid press <enter> to continue messages
      vim.opt.cmdheight = 1

      -- show a cursor line on the current line
      vim.opt.cursorline = true

      -- show line numbers
      vim.opt.number = true

      -- updated for noice.nvim
      -- updating screen during macro playback
      vim.opt.lazyredraw = false

      -- always display the status line
      vim.opt.laststatus = 2

      -- never.ring.the.bell
      vim.opt.belloff = "all"
      vim.opt.visualbell = true

      -- stop certain movements going to the start of the line
      vim.opt.startofline = false

      -- decides the newline format. \n is the superior newline.
      vim.opt.fileformat = "unix"

      -- newline detection. prefer unix but if neovim doesn't find a unix newline,
      -- it will drop down to dos.
      vim.opt.fileformats = "unix,dos"

      -- Intelligent filetype detection
      vim.cmd([[ filetype indent plugin on ]])

      -- Default fold level
      vim.opt.foldlevel = 100

      -- Search and Replace
      -----------------------------------------------------------------
      -- highlight searches
      vim.opt.hlsearch = true

      -- incremental search
      vim.opt.incsearch = true
      --
      -- shows the effects of a command incrementally, as you type.
      vim.opt.inccommand = "nosplit"

      -- ignore case by default
      vim.opt.ignorecase = true

      -- case sensitive searches if uppercase letters are used
      vim.opt.smartcase = true

      -- turn on global by default
      vim.opt.gdefault = true

      -- Word Wrap and Indentation
      -----------------------------------------------------------------
      vim.opt.textwidth = 0
      vim.opt.wrap = true
      vim.opt.shiftwidth = 2
      vim.opt.softtabstop = 2
      vim.opt.expandtab = true
      vim.opt.smarttab = true
      vim.opt.tabstop = 2
      -- copy indentation from current line to next
      vim.opt.autoindent = true
      -- automatically add indentation
      vim.opt.smartindent = true

      -- Eyecandy
      -----------------------------------------------------------------
      -- Need me those colors
      vim.opt.termguicolors = true

      -- Turn on syntax highlighting
      vim.cmd([[ syntax on ]])

      -- Timers, etc for Keybindings
      -----------------------------------------------------------------
      -- quickly time out on keycodes, but not on mappings
      vim.opt.timeout = false
      vim.opt.ttimeout = true
      vim.opt.ttimeoutlen = 200

      -- Smaller updatetime for CursorHold & CursorHoldI
      vim.opt.updatetime = 400

      -- TODO: use $XDG_CACHE_HOME
      -- TODO: disable cache for root
      local home = vim.env.HOME

      vim.opt.undofile = true
      vim.opt.undodir = home .. "/.cache/nvim/undo/"

      vim.opt.backup = true
      vim.opt.backupdir = home .. "/.cache/nvim/backup/"

      vim.opt.swapfile = true
      vim.opt.directory = home .. "/.cache/nvim/swap/"
      vim.opt.backupcopy = "yes"
    '';

  # TODO: pair this up with plugins
  programs.neovim.extraPackages = with pkgs; [];
  programs.neovim.enable = true;
  programs.neovim.withNodeJs = false;
  programs.neovim.withRuby = false;
  programs.neovim.withPython3 = false;

  programs.neovim.package = pkgs.neovim-unwrapped.overrideAttrs {
    checkPhase = ''
      errlog=$(mktemp)
      stdlog=$(mktemp)

      ./bin/nvim --headless +q! 1>> "$stdlog" 2> "$errlog"
      if [[ -s "$errlog" ]]; then
          # File exists and has a size greater than zero
          err=$(cat $errlog)
          rm -f "$errlog"
          rm -f "$stdlog"
          echo $err >&2
          exit 1
      else
        echo "ok"
      fi
      rm -f "$errlog"
      rm -f "$stdlog"
    '';
  };

  #systemd.user.startServices = true;
  #systemd.user.services.neovim-config-test = {
  #  Unit.Description = "Neovim - Config Test";
  #  Unit.X-Restart-Triggers = [ "/home/menixator/.config/nvim/init.lua" ];
  #  Install.WantedBy = [ "default.target" ];
  #  Service = let
  #    start = pkgs.writeShellScript "neovim-test" ''
  #      errlog=$(mktemp)
  #      stdlog=$(mktemp)

  #      ${config.programs.neovim.finalPackage}/bin/nvim --headless +q! 1>> "$stdlog" 2> "$errlog"
  #      if [[ -s "$errlog" ]]; then
  #          # File exists and has a size greater than zero
  #          err=$(cat $errlog)
  #          rm -f "$errlog"
  #          rm -f "$stdlog"
  #          echo $err >&2
  #          exit 1
  #      else
  #        echo "ok"
  #      fi
  #      rm -f "$errlog"
  #      rm -f "$stdlog"
  #    '';

  #  in {
  #    Type = "oneshot";
  #    ExecStart = start;
  #    ExecReload = start;
  #  };
  #};
}
