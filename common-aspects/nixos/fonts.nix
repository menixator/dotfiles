{
  flake.aspects.nixos.common.fonts = { pkgs, ... }: {

    # Use noto monochrome emoji as the default emoji font
    # TODO: maybe try out openmoji

    fonts.fontconfig.defaultFonts.emoji = [ "Noto Emoji" ];

    fonts.enableDefaultPackages = false;
    fonts.packages = with pkgs; [
      dejavu_fonts
      freefont_ttf
      gyre-fonts # TrueType substitutes for standard PostScript fonts
      liberation_ttf
      unifont
      openmoji-black
      noto-fonts-monochrome-emoji
    ];
  };
}
