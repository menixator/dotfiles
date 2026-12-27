{
  flake.aspects.home.common.topiary =
    {
      pkgs,
      self,
      config,
      inputs',
      ...
    }:
    {

      home.packages = with pkgs; [
        inputs'.topiary.packages.default
      ];

      xdg.configFile."topiary/languages.ncl".text =

        # 74ff80b2cff6d68286747a3de45531965ad2cf38
        let
          treesitter-nu-grammar = pkgs.tree-sitter.buildGrammar {
            language = "nu";
            version = "0.0.0+rev=74ff80b2";
            src = pkgs.fetchFromGitHub {
              owner = "nushell";
              repo = "tree-sitter-nu";
              rev = "74ff80b2cff6d68286747a3de45531965ad2cf38";
              hash = "sha256-de5r6BAtb/q4EiAwsBqvqt1uIIAp8R53s4871pHtwvY=";
            };
            meta.homepage = "https://github.com/nushell/tree-sitter-nu";
          };
        in

        #nickel
        ''
          {
            languages = {
              nu = {
                extensions = ["nu"],
                grammar.source.path = "${treesitter-nu-grammar}/parser"
              },
            },
          }
        '';

      xdg.configFile."topiary/queries/nu.scm".source = "${
        (pkgs.callPackage "${self}/pkgs/topiary-nushell.nix" { })
      }/nu.scm";
      #home.sessionVariables.TOPIARY_CONFIG_FILE
      home.sessionVariables.TOPIARY_LANGUAGE_DIR = "${config.xdg.configHome}/topiary/queries";
    };
}
