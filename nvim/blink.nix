{
  flake.aspects.home.nvim.blink = _: {
    programs.nixvim.plugins.blink-cmp = {
      enable = true;
      settings = {
        # 'default' (recommended) for mappings similar to built-in completions (C-y to accept)
        # 'super-tab' for mappings similar to vscode (tab to accept)
        # 'enter' for enter to accept
        # 'none' for no mappings
        #
        # All presets have the following mappings:
        # C-space: Open menu or open docs if already open
        # C-n/C-p or Up/Down: Select next/previous item
        # C-e: Hide menu
        # C-k: Toggle signature help (if signature.enabled = true)
        #
        # See :h blink-cmp-config-keymap for defining your own keymap
        # Fallbacks:
        # fallback: Runs the next non-blink keymap, or runs the built-in neovim binding
        # fallback_to_mappings: Runs the next non-blink keymap (not built-in behavior)
        keymap = {
          preset = "default";
          "<CR>" = [
            "accept"
            "fallback"
          ];
          #"<C-k>" = ["select_prev" "fallback" ];
          #"<C-j>" = [ "select_next" "fallback" ];
        };

        signature.enabled = true;

        appearance.nerd_font_variant = "mono";
        # https://cmp.saghen.dev/configuration/completion#list
        completion.list.selection = {
          preselect = false;
          auto_insert = false;
        };
        completion.menu.auto_show = false; # only show menu on manual <C-space>
        # Ghost text
        completion.ghost_text = {
          enabled = true;
          # Show the ghost text when an item has been selected
          show_with_selection = true;
          # Show the ghost text when no item has been selected, defaulting to the first item
          show_without_selection = true;
          # Show the ghost text when the menu is open
          show_with_menu = false;
          # Show the ghost text when the menu is closed
          show_without_menu = true;
        };

        completion.documentation.auto_show = false;
        sources = {
          default = [
            "lsp"
            "path"
            "snippets"
            "neorg"
          ];
          providers = {
            # create provider
            neorg = {
              # IMPORTANT: use the same name as you would for nvim-cmp
              name = "neorg";
              module = "blink.compat.source";

              # all blink.cmp source config options work as normal:
              score_offset = -3;

              # this table is passed directly to the proxied completion source
              # as the `option` field in nvim-cmp"s source config
              #
              # this is NOT the same as the opts in a plugin's lazy.nvim spec
              opts = {

                # If you'd like to use a `name` that does not exactly match nvim-cmp,
                # set `cmp_name` to the name you would use for nvim-cmp, for instance:
                # cmp_name = "digraphs"
                # then, you can set the source's `name` to whatever you like.
              };
            };
          };
        };

        # the neovim package comes with the rust package pre-built!
        fuzzy.implementation = "rust";

        fuzzy.prebuilt_binaries = {
          download = false;
        };
      };
    };

    programs.nixvim.plugins.blink-compat.enable = true;

  };
}
