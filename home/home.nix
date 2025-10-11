{
  config,
  pkgs,
  kit,
  ...
}:
{
  imports = [
    ./nvim/nvim.nix
    ./starship.nix
    ./xdg.nix
  ];

  sops.age.sshKeyPaths = [ "${config.home.homeDirectory}/.ssh/id_ed25519" ];

  # maybe install this at the system level?
  programs.nix-index = {
    enable = true;
  };

  #xsession = {
  #  enable = true;
  #  windowManager.i3.enable = true;
  #};

  programs.less.enable = true;
  #programs.lesspipe.enable = true;

  #programs.xserver.enable = true;

  #programs.beets.package = pkgs.beets.override { enableCheck = true; };
  #programs.neovim.package = pkgs.
  home.username = "menixator";
  home.homeDirectory = "/home/menixator";

  #programs.vim.enable = true;

  # bat, a cat clone with additional features
  programs.bat.enable = true;
  programs.bat.config.theme = "tokyostorm";
  programs.bat.themes = {
    tokyostorm = {
      src = pkgs.vimPlugins.tokyonight-nvim;
      file = "extras/sublime/tokyonight_storm.tmTheme";
    };
  };

  # the de-facto json data wrangler(with absolutely terrible syntax)
  programs.jq.enable = true;

  programs.git = {
    enable = true;
    userEmail = "3684951+menixator@users.noreply.github.com";
    userName = "menixator";

    extraConfig = {
      init.defaultBranch = "main";
      push.autoSetupRemote = true;

      # Sign all commits using ssh key
      commit.gpgsign = true;
      # TODO: start using ED25519 key
      user.signingkey = "~/.ssh/id_ed25519.pub";
      gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
      gpg.format = "ssh";

    };
  };

  home.file.".ssh/allowed_signers".text = ''
    * ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCxePDqdTy8EoZHcyArbtlqvp3Cz2FbexmOFjLg3DmRklIp4sfD8y9bfhBohMeeIB6crrUrrCoGyfoHtFpUsKOfLT4pzAOlbev8mUTMA7TzU13KLDY9ZuvH//gJoaiDgYk4zkaywvlqDkioMh63AhfbvMMpnWDEi7LeWamb4nN3zecespUV8PsNxMobQuffPpA+sL1cUcm2pf62ZIvad1JmV0Ad+rR42z9ITTTrFJVdOx0UD6mDPFovm5/V9EMpRqo3+ZItToNGY8v0iP9CjulxQfWY7S+im/wHExXADfK0wNM5J3bUcCa8wGux0/f3qunaCWaQnJ78whUV3+yWn7UXv9x/+OH3MHqO9TYk+mkbpTSkg0DPEk81d4TfStrtlsniq7H4mwFQTDNNZM1WWifiQGk6oj1drsEJXd4LThryC7kiDMWdO3fCUQdZNvlI1uNrBJPf1NCgCCX456jApDPU57SSAl8TI0g2OEywXpwwxTGDUHuNedy6I5tVX2ClAJs= menixator@artemis
  '';

  programs.gh.enable = true;

  programs.direnv = {
    enable = true;
    config.global.hide_env_diff = true;
    config.global.warn_timeout = 0;
    nix-direnv.enable = true;
  };

  programs.less.colors = {
    enable = true;

    # -Dd+m: bold text with preserve formatting in magenta
    bold = {
      foreground = "magenta";
      preserveFormatting = true; # The + modifier
    };

    # -Du+g: underlined text with preserve formatting in green
    underlined = {
      foreground = "green";
      preserveFormatting = true; # The + modifier
    };

    # -DPb~: prompts in blue with standout attribute
    prompts = {
      foreground = "blue";
      attributes = [ "standout" ]; # ~ means standout
    };

    # -DEkr: errors in black foreground on red background
    errors = {
      foreground = "black";
      background = "red";
    };

    # -DS+y~: search results in yellow with standout attribute
    # Note: S is uppercase so + doesn't apply (preserve formatting only works for lowercase)
    # The + in the original flag might be an error or misunderstanding
    searchResults = {
      foreground = "yellow";
      attributes = [ "standout" ]; # ~ means standout
    };
  };
  #
  programs.fish = {
    enable = true;
    plugins = with pkgs.fishPlugins; [
      {
        name = "fzf-fish";
        inherit (fzf-fish) src;
      }

      # this is a completions framework but it needs tweaking

      #{
      #  name = "fifc";
      #  src = pkgs.fetchFromGitHub {
      #    owner = "gazorby";
      #    repo = "fifc";
      #    rev = "main";
      #    sha256 = "sha256-Nrart7WAh2VQhsDDe0EFI59TqvBO56US2MraqencxgE=";
      #  };
      #}
    ];

    # color testing repo: https://github.com/termstandard/colors

    shellInit =
      # fish
      ''
          # Hide the welcome message
          set fish_greeting

          # set the theme
          source ${pkgs.vimPlugins.tokyonight-nvim}/extras/fish/tokyonight_storm.fish

          # shows the journalctl logs of the last invocation of the service only
          function jc  -d "Shows the journalctl logs of the last invocation of the service only" -w journalctl
              command journalctl _SYSTEMD_INVOCATION_ID=$(systemctl show -p InvocationID --value $argv[1] ) $argv[2..-1]
          end


          # renew a cert
          function renew-cert -d "Renews a LetsEncrypt Cert"
            echo nix-shell -p certbot --run "sudo certbot certonly --manual --preferred-challenges dns -d $argv[1]"
            command nix-shell -p certbot --run "sudo certbot certonly --manual --preferred-challenges dns -d $argv[1]"
          end

          # better ip command
          function i  -d "Better ip command" -w ip
              command ip -br -color=always $argv[1..-1]
          end

          alias d="git diff"
          alias s="git status"

          alias gc="git checkout"
          alias gd="git diff"
          alias gds="git diff --staged"
          alias gs="git status"

        set -xg MANPAGER 'less -R --use-color -Dd+m -Du+g'
        set -xg MANROFFOPT '-P -c'

        set -gx LESS '-R -s'
        set -gx GROFF_NO_SGR yes # fedora

        # reverse video mode
      '';
  };

  home.sessionVariables =

    let
      ansi = seq: "$(printf \"${seq}\")";
    in
    {

      #https://gist.github.com/izabera/9903f9d942e2667ef2cb
      # https://man.freebsd.org/cgi/man.cgi?query=termcap&sektion=5&format=html
      # https://github.com/decors/fish-colored-man/blob/master/functions/man.fish
      # https://wiki.archlinux.org/title/Color_output_in_console#man

      # turn on half-bright mode
      LESS_TERMCAP_mh = ansi (kit.ansi.combine [ kit.ansi.dim ]);
      #export LESS_TERMCAP_ZN="$(tput ssubm)"
      #export LESS_TERMCAP_ZV="$(tput rsubm)"
      #export LESS_TERMCAP_ZO="$(tput ssupm)"
      #export LESS_TERMCAP_ZW="$(tput rsupm)"
      # reverse video mode
      LESS_TERMCAP_mr = ansi (kit.ansi.combine [ kit.ansi.reverse ]);

      # blink
      LESS_TERMCAP_mb = ansi (kit.ansi.combine [ (kit.ansi.fgHex "#5fafd7") ]);
      # bold
      LESS_TERMCAP_md = ansi (
        kit.ansi.combine [
          kit.ansi.bold
          (kit.ansi.fg "magenta")
        ]
      );
      # reset
      LESS_TERMCAP_me = ansi kit.ansi.reset;
      # standout
      LESS_TERMCAP_so = ansi (kit.ansi.combine [ (kit.ansi.fgHex "#949494") ]);
      # exit standout mode
      LESS_TERMCAP_se = ansi kit.ansi.reset;

      # underline start
      LESS_TERMCAP_us = ansi (
        kit.ansi.combine [
          (kit.ansi.fg "green")
          kit.ansi.underline
        ]
      );
      # underline end
      LESS_TERMCAP_ue = ansi kit.ansi.reset;

      EDITOR = "nvim";
    };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  home.packages = with pkgs; [
    comma
    nodePackages.prettier

    nixpkgs-fmt
    gcc

    htop
    btop
    nix-output-monitor
    tmux
    #binutils
    bear
    fd
    tree
    ripgrep
    findutils
    dig

    # Download managers
    wget
    aria2

    # task runners
    just

    zip
    unzip
    # Interactively browse dependency graphs of Nix derivations.
    nix-tree
    sops
    age
    #nixopsUnstable

    # sqlite package doesnt have readline enable
    sqlite-interactive
    deploy-rs

    # GIT_EXTERNAL_DIFF=difft git diff
    # GIT_EXTERNAL_DIFF=difft git show HEAD --ext-diff
    # GIT_EXTERNAL_DIFF=difft git log -p --ext-diff
    difftastic

    bandwhich
    nethogs
    iftop

    hdparm
    smartmontools
    # lsusb
    usbutils
    #lspci
    pciutils
  ];

  home.file."startwm.sh" = {
    executable = true;
    text =
      # bash
      ''
        #!/usr/bin/env bash
        # setting up the user's dbus daemon
        if test -z "$DBUS_SESSION_BUS_ADDRESS"; then
          eval $(dbus-launch --exit-with-session --sh-syntax)
        fi

        systemctl --user import-environment DISPLAY XAUTHORITY

        if command -v dbus-update-activation-environment >/dev/null 2>&1; then
          dbus-update-activation-environment DISPLAY XAUTHORITY
        fi

        # set the background if the ~/.fehbg file exists
        if [[ -f ~/.fehbg ]]; then
          ~/.fehbg &
        fi

        exec ${pkgs.i3}/bin/i3
      '';
  };
  home.sessionVariablesExtra =
    # bash
    ''


    '';

  home.file.".xinitrc" = {
    text =
      # bash
      ''

        # setting up the user's dbus daemon
        if test -z "$DBUS_SESSION_BUS_ADDRESS"; then
          eval $(dbus-launch --exit-with-session --sh-syntax)
        fi

        systemctl --user import-environment DISPLAY XAUTHORITY

        if command -v dbus-update-activation-environment >/dev/null 2>&1; then
          dbus-update-activation-environment DISPLAY XAUTHORITY
        fi
        exec ${pkgs.i3}/bin/i3
      '';
    executable = true;
  };

  programs.gpg = {
    enable = true;
    settings = {
      use-agent = true;
    };
  };

  services.gpg-agent = {
    enable = true;
    enableSshSupport = false;
  };

  # You can update Home Manager without changing this value. See
  # the Home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "22.05";
}
