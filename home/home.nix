{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../common/modules/xserver.nix
    #../common/modules/neovim
    ./nvim
    ./ssh.nix
    ./starship.nix
    ./xdg.nix
  ];

  sops.age.sshKeyPaths = ["${config.home.homeDirectory}/.ssh/id_ed25519"];

  #xsession = {
  #  enable = true;
  #  windowManager.i3.enable = true;
  #};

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
    userEmail = config.hush.primaryEmail;
    userName = "menixator";

    difftastic.enable = true;

    extraConfig = {
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
    };
  };
  programs.gh.enable = true;

  #
  programs.fish = {
    enable = true;
    plugins = with pkgs.fishPlugins; [
      {
        name = "fzf-fish";
        src = fzf-fish.src;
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
      /*
      fish
      */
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

        alias gc="git checkout"
        alias gd="git diff"
        alias gs="git status"
      '';
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  home.packages = with pkgs; [
    comma
    nodePackages.prettier
    (nodePackages.pnpm.override {
      src = pkgs.fetchurl {
        url = "https://registry.npmjs.org/pnpm/-/pnpm-7.33.0.tgz";
        hash = "sha512-Mx97pT+pbYWesDFARX3YbBADaXHQ8G5uZALx4WsbQVprGWFfTM+eSCygWUrhJ/KX6Qr51S7SwB6DTjFPx+8YHw==";
      };
    })

    nixpkgs-fmt
    gcc

    htop
    btop
    nix-output-monitor
    tmux
    #binutils
    bear
    fd
    (tree-sitter.withPlugins (_: tree-sitter.allGrammars))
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
  ];

  home.file."startwm.sh" = {
    executable = true;
    text =
      /*
      bash
      */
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

  home.sessionVariables.EDITOR = "nvim";
  home.sessionVariablesExtra =
    /*
    bash
    */
    ''
      export PATH="$PATH:/home/menixator/.cargo/bin"

      ## TODO: move them to less config
      ## TODO: convert these to proper variables
      ### begin blinking
      #export LESS_TERMCAP_mb=$'\E[0;103m'
      ## begin bold
      #export LESS_TERMCAP_md=$'\E[0;93m'
      ##turn off bold, blink and underline
      #export LESS_TERMCAP_me=$'\E[0m'

      ##stop standout
      #export LESS_TERMCAP_se=$'\E[0m'

      ## begin standout-mode - info box
      #export LESS_TERMCAP_so="$(tput setaf 0; tput setab 3)"

      ## begin underline
      #export LESS_TERMCAP_us=$'\E[04;32m'
      ## end underline
      #export LESS_TERMCAP_ue=$'\E[0m'

      #export LESS_TERMCAP_mr="$(tput rev)"
      #export LESS_TERMCAP_mh="$(tput dim)"
      #export LESS_TERMCAP_ZN="$(tput ssubm)"
      #export LESS_TERMCAP_ZV="$(tput rsubm)"
      #export LESS_TERMCAP_ZO="$(tput ssupm)"
      #export LESS_TERMCAP_ZW="$(tput rsupm)"

    '';

  home.file.".xinitrc" = {
    text =
      /*
      bash
      */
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
    settings = {use-agent = true;};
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
