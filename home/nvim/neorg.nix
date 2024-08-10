{
  nixvim,
  pkgs,
  bleeding,
  ...
}:
let
  # the docs suggested using config.lib.nixvim?
  # but that did not work?
  # just gonna use the flake output
  lua' = nixvim.lib.${pkgs.system}.helpers;
  bleeding-pkgs = bleeding.legacyPackages.${pkgs.system};
in
{
  #nixpkgs.overlays = [neorg-overlay.overlays.default];

  # TODO: use tree-sitter from neorg
  # tree-sitter installs a neorg grammar by default but its old
  # The tree-sitter languages are: tree-sitter-norg and tree-sitter-norg-meta
  # TODO: revise these options. They are super old
  programs.nixvim.plugins.neorg = {
    enable = true;
    package = bleeding-pkgs.vimPlugins.neorg;
    modules =
      let
        default = lua'.emptyTable;
      in
      {
        "core.defaults" = default;
        "core.concealer".config = default;
        # TODO: requires nvim-cmp. So lets do some checking here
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
  programs.nixvim.extraPlugins = [
    (pkgs.vimUtils.buildVimPlugin { inherit (pkgs.luaPackages.lua-utils-nvim) pname version src; })

    (pkgs.vimUtils.buildVimPlugin { inherit (pkgs.luaPackages.pathlib-nvim) pname version src; })

    (pkgs.vimUtils.buildVimPlugin { inherit (pkgs.luaPackages.nvim-nio) pname version src; })
  ];
  programs.nixvim.extraLuaPackages = [ ];
}
