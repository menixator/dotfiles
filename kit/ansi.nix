{ lib }:
let
  inherit (lib) concatStringsSep;

  # ANSI escape sequence prefix
  esc = "\\e[";

  # Basic ANSI color codes (3/4-bit colors)
  colors = {
    # Foreground colors (30-37)
    black = 30;
    red = 31;
    green = 32;
    yellow = 33;
    blue = 34;
    magenta = 35;
    cyan = 36;
    white = 37;

    # Bright foreground colors (90-97)
    brightBlack = 90;
    brightRed = 91;
    brightGreen = 92;
    brightYellow = 93;
    brightBlue = 94;
    brightMagenta = 95;
    brightCyan = 96;
    brightWhite = 97;
  };

  # Background colors (add 10 to foreground codes)
  bgColors = lib.mapAttrs (_name: code: code + 10) colors;

  # Text attributes
  attributes = {
    reset = 0;
    bold = 1;
    dim = 2;
    italic = 3;
    underline = 4;
    blink = 5;
    reverse = 7; # standout/reverse video
    strikethrough = 9;

    # Reset specific attributes
    noBold = 22;
    noItalic = 23;
    noUnderline = 24;
    noBlink = 25;
    noReverse = 27;
    noStrikethrough = 29;
  };

in
rec {

  # Generate ANSI escape sequence
  # ansi [1, 32] -> "\\e[1;32m"
  ansi = codes: "${esc}${concatStringsSep ";" (map toString codes)}m";

  # Reset all formatting
  reset = ansi [ attributes.reset ];

  # Text attributes
  bold = ansi [ attributes.bold ];
  dim = ansi [ attributes.dim ];
  italic = ansi [ attributes.italic ];
  underline = ansi [ attributes.underline ];
  blink = ansi [ attributes.blink ];
  reverse = ansi [ attributes.reverse ]; # standout
  standout = reverse; # alias
  strikethrough = ansi [ attributes.strikethrough ];

  # Reset specific attributes
  noBold = ansi [ attributes.noBold ];
  noItalic = ansi [ attributes.noItalic ];
  noUnderline = ansi [ attributes.noUnderline ];
  noBlink = ansi [ attributes.noBlink ];
  noReverse = ansi [ attributes.noReverse ];
  noStrikethrough = ansi [ attributes.noStrikethrough ];

  # 3/4-bit foreground colors
  fg = lib.mapAttrs (_name: code: ansi [ code ]) colors;

  # 3/4-bit background colors
  bg = lib.mapAttrs (_name: code: ansi [ code ]) bgColors;

  # 8-bit (256) color support
  # fg256 42 -> "\\e[38;5;42m"
  fg256 =
    color:
    ansi [
      38
      5
      color
    ];

  # bg256 42 -> "\\e[48;5;42m"
  bg256 =
    color:
    ansi [
      48
      5
      color
    ];

  # 24-bit RGB color support
  # fgRgb 255 128 0 -> "\\e[38;2;255;128;0m"
  fgRgb =
    r: g: b:
    ansi [
      38
      2
      r
      g
      b
    ];

  # bgRgb 255 128 0 -> "\\e[48;2;255;128;0m"
  bgRgb =
    r: g: b:
    ansi [
      48
      2
      r
      g
      b
    ];
  parseHex = num: (builtins.fromTOML "value=${num}").value;

  # Convenience function to parse hex colors
  # fgHex "ff8000" -> "\\e[38;2;255;128;0m"
  fgHex =
    hex:
    let
      # Remove # if present
      cleanHex = lib.removePrefix "#" hex;
      # Parse hex to RGB
      r = parseHex ("0x" + lib.substring 0 2 cleanHex);
      g = parseHex ("0x" + lib.substring 2 2 cleanHex);
      b = parseHex ("0x" + lib.substring 4 2 cleanHex);
    in
    fgRgb r g b;

  bgHex =
    hex:
    let
      cleanHex = lib.removePrefix "#" hex;
      r = parseHex ("0x" + lib.substring 0 2 cleanHex);
      g = parseHex ("0x" + lib.substring 2 2 cleanHex);
      b = parseHex ("0x" + lib.substring 4 2 cleanHex);
    in
    bgRgb r g b;

  # Combine multiple ANSI codes
  # combine [bold (fg.red) (bg.white)] -> "\\e[1;31;47m"
  combine =
    codes:
    let
      # Extract numeric codes from escape sequences
      extractCodes =
        code:
        let
          # Remove escape prefix and 'm' suffix
          stripped = lib.removePrefix esc (lib.removeSuffix "m" code);
        in
        lib.splitString ";" stripped;

      allCodes = lib.flatten (map extractCodes codes);
    in
    ansi (map lib.toInt allCodes);

  # Export color codes for direct access
  inherit colors bgColors attributes;
}
