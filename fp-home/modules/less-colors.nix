{
  flake.modules.homeManager.less-colors =
    { config, lib, ... }:

    with lib;

    let
      cfg = config.programs.less.colors;

      colorEnum = types.enum [
        # Normal colors
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "white"
        # Bright colors
        "brightBlack"
        "brightRed"
        "brightGreen"
        "brightYellow"
        "brightBlue"
        "brightMagenta"
        "brightCyan"
        "brightWhite"
        # Default
        "default"
      ];

      colorToLetter =
        color:
        {
          black = "k";
          red = "r";
          green = "g";
          yellow = "y";
          blue = "b";
          magenta = "m";
          cyan = "c";
          white = "w";
          brightBlack = "K";
          brightRed = "R";
          brightGreen = "G";
          brightYellow = "Y";
          brightBlue = "B";
          brightMagenta = "M";
          brightCyan = "C";
          brightWhite = "W";
          default = "-";
        }
        .${color};

      baseColorOptions = {
        foreground = mkOption {
          type = types.nullOr (types.either colorEnum types.int);
          default = null;
          description = ''
            Foreground color. Can be:
            - A color name: black, red, green, yellow, blue, magenta, cyan, white
            - A bright color: brightBlack, brightRed, brightGreen, brightYellow, brightBlue, brightMagenta, brightCyan, brightWhite
            - An 8-bit color integer (0-255)
            - "default" to use default color
          '';
        };

        background = mkOption {
          type = types.nullOr (types.either colorEnum types.int);
          default = null;
          description = ''
            Background color. Same format as foreground color.
          '';
        };

        attributes = mkOption {
          type = types.listOf (
            types.enum [
              "standout"
              "underline"
              "bold"
              "blinking"
            ]
          );
          default = [ ];
          description = ''
            Text attributes to apply in addition to colors.
            - standout: Reverse video
            - underline: Underlined text
            - bold: Bold text  
            - blinking: Blinking text
          '';
        };
      };

      colorType = types.submodule {
        options = baseColorOptions;
      };

      formattingColorType = types.submodule {
        options = baseColorOptions // {
          preserveFormatting = mkOption {
            type = types.bool;
            default = false;
            description = ''
              If true, adds a '+' modifier to preserve the original formatting 
              in addition to applying the specified color.
            '';
          };
        };
      };

      formatColor =
        color:
        let
          formatColorValue =
            value:
            if value == null then
              ""
            else if builtins.isString value then
              colorToLetter value
            else
              toString value;

          fg = formatColorValue color.foreground;
          bg = formatColorValue color.background;
          colorStr = if bg == "" then fg else "${fg}${bg}";

          attrMap = {
            standout = "s";
            underline = "u";
            bold = "d";
            blinking = "l";
          };

          attrs = concatStrings (map (attr: attrMap.${attr}) color.attributes);
          preservePrefix = if (color ? preserveFormatting) && color.preserveFormatting then "+" else "";
        in
        if colorStr == "" && attrs == "" then "" else "${preservePrefix}${colorStr}${attrs}";

      generateColorFlags =
        colors:
        let
          colorEntries = filterAttrs (
            name: value: name != "enable" && value != null && formatColor value != ""
          ) colors;

          selectorMap = {
            binary = "B";
            control = "C";
            errors = "E";
            headers = "H";
            marks = "M";
            lineNumbers = "N";
            prompts = "P";
            rscroll = "R";
            searchResults = "S";
            standout = "s";
            underlined = "u";
            bold = "d";
          };

          flagList = mapAttrsToList (
            name: color:
            let
              selector = selectorMap.${name};
              colorValue = formatColor color;
            in
            "-D${selector}${colorValue}"
          ) colorEntries;
        in
        flagList;

    in
    {
      options.programs.less.colors = {
        enable = mkEnableOption "color configuration for less";

        binary = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for binary characters";
        };

        control = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for control characters";
        };

        errors = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for errors and informational messages";
        };

        headers = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for header lines and columns (requires --header option)";
        };

        marks = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for mark letters in the status column";
        };

        lineNumbers = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for line numbers (requires -N option)";
        };

        prompts = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for prompts";
        };

        rscroll = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for the rscroll character";
        };

        searchResults = mkOption {
          type = types.nullOr colorType;
          default = null;
          description = "Color for search results";
        };

        standout = mkOption {
          type = types.nullOr formattingColorType;
          default = null;
          description = "Color for standout text (supports preserveFormatting)";
        };

        underlined = mkOption {
          type = types.nullOr formattingColorType;
          default = null;
          description = "Color for underlined text (supports preserveFormatting)";
        };

        bold = mkOption {
          type = types.nullOr formattingColorType;
          default = null;
          description = "Color for bold text (supports preserveFormatting)";
        };
      };

      config = mkIf cfg.enable {
        home.sessionVariables.LESS =
          let
            colorFlags = generateColorFlags cfg;
            # -R is required otherwise it breaks things like git log/diff
            useColorFlag =
              if colorFlags != [ ] then
                [
                  "-R"
                  "--use-color"
                ]
              else
                [ ];
          in
          lib.strings.concatStringsSep " " (useColorFlag ++ colorFlags);

        programs.less = {
          enable = mkDefault true;
        };
      };
    };
}
