{
  flake.aspects.home.common.starship = {
    programs.starship = {
      enable = true;
      enableFishIntegration = true;
      enableBashIntegration = true;
      settings = {
        package.symbol = "󰏗";
        package.format = "[$symbol ]($style)[ $version ](fg:#444b6f) ";

        rust.symbol = "󱘗";
        rust.format = " $symbol [$version](fg:#444b6f) ";
        rust.style = "";

        aws.symbol = " ";

        buf.symbol = " ";

        c.symbol = " ";

        conda.symbol = " ";

        dart.symbol = " ";

        directory.read_only = " 󰌾";

        docker_context.symbol = " ";

        elixir.symbol = " ";

        elm.symbol = " ";

        git_branch.symbol = " ";

        golang.symbol = " ";

        haskell.symbol = " ";

        hg_branch.symbol = " ";

        java.symbol = " ";

        julia.symbol = " ";

        memory_usage.symbol = " ";

        nim.symbol = " ";

        nix_shell.symbol = " ";
        nix_shell.format = "via [$symbol$name( \\($state\\))]($style) ";

        nodejs.symbol = "󰎙 ";

        python.symbol = " ";
        hostname.ssh_symbol = "󰣀 ";

        spack.symbol = "🅢 ";
      };
    };
  };
}
