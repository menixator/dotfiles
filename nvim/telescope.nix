{
  flake.aspects.home.nvim.telescope =
    { inputs, ... }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
    in
    {
      programs.nixvim.plugins.telescope = {
        enable = true;
        keymaps = {
          # TODO: improve the file finder
          # - it should highlight/pre-select the current file
          # it should populate the files closest to the current file first
          # the final list should be in some order
          # Related: https://www.jonashietala.se/blog/2024/05/08/browse_posts_with_telescopenvim/
          "<leader><leader>" = {
            action = "find_files";
            mode = [ "n" ];
            options = {
              desc = "Find files";
            };
          };

          # <c-leader> wont work here
          "<c-space>" = {
            action = "live_grep";
            mode = [ "n" ];
            options = {
              desc = "Live Grep in files";
            };
          };
        };

        settings = {
          defaults = {
            initial_mode = "insert";
            theme = "dropdown";
            results_title = false;
            path_display = [ "truncate" ];
            sorting_strategy = "ascending";
            layout_strategy = "center";
            preview = true;
            border = true;
            layout_config = {
              width =
                nixvim.mkRaw
                  # lua
                  ''
                    function(_, max_columns, _)
                      return math.min(max_columns, 106)
                    end
                  '';

              height =
                nixvim.mkRaw
                  # lua
                  ''
                    function(_, _, max_lines)
                      return math.min(max_lines, 20)
                    end
                  '';
            };
            mappings = {
              i = {
                # move down in insert mode
                "<c-j>" = nixvim.mkRaw ''
                  require("telescope.actions").move_selection_next
                '';
                # move up in insert mode
                "<c-k>" = nixvim.mkRaw ''
                  require("telescope.actions").move_selection_previous
                '';
                # esc to close even in insert mode
                "<esc>" = nixvim.mkRaw ''
                  require("telescope.actions").close
                '';
              };

              n = {
                # esc to close
                "<esc>" = nixvim.mkRaw ''
                  require("telescope.actions").close
                '';
              };
            };
            borderchars = {
              prompt = [
                "─"
                "│"
                " "
                "│"
                "╭"
                "╮"
                "│"
                "│"
              ];
              results = [
                "─"
                "│"
                "─"
                "│"
                "├"
                "┤"
                "╯"
                "╰"
              ];
              preview = [
                "─"
                "│"
                "─"
                "│"
                "╭"
                "╮"
                "╯"
                "╰"
              ];
            };
          };
        };
      };
    };
}
