{
  flake.aspects.home.nvim.oil = _: {
    programs.nixvim.plugins.oil.enable = true;
    programs.nixvim.keymaps = [
      {
        action = "<Cmd>Oil<CR>";
        key = "-";
        mode = [ "n" ];
        options = {
          silent = true;
          desc = "Open parent directory";
        };
      }
    ];
  };
}
