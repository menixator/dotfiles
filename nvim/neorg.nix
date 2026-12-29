{
  flake.aspects.home.nvim.neorg =
    {
      inputs,
      ...
    }:
    let
      nixvim = inputs.nixvim.lib.nixvim;
    in
    {
      #nixpkgs.overlays = [neorg-overlay.overlays.default];

      # TODO: use tree-sitter from neorg
      # tree-sitter installs a neorg grammar by default but its old
      # The tree-sitter languages are: tree-sitter-norg and tree-sitter-norg-meta
      # TODO: revise these options. They are super old
      programs.nixvim.plugins.neorg = {
        enable = true;
        settings.load =
          let
            default = nixvim.emptyTable;
          in
          {
            "core.defaults" = default;
            "core.concealer".config = default;
            # TODO: requires nvim-cmp. So lets do some checking here
            # This will also work with blink-compat
            "core.completion".config.engine = "nvim-cmp";

            "core.qol.toc".config = default;
            "core.export".config = default;
            "core.dirman" = {
              config = {
                workspaces = {
                  notes = "~/notes";
                };
              };
            };
          };
      };

      #programs.nixvim.extraPlugins = ["${bleeding-pkgs.luajitPackages.lua-utils-nvim}/share/" ];
    };
}
