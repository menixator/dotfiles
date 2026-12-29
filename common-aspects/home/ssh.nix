{
  flake.aspects.home.common.ssh =
    {
      pkgs,
      config,
      hush,
      self,
      ...
    }:
    {
      imports = [ self.aspects.home.common.deploy-ssh ];
      # TODO: gpg-agent

      programs.ssh = {
        enable = true;

        enableDefaultConfig = false;
        settings = {
          "github.com" = {
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "gist.github.com" = {
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "titan" = {
            identitiesOnly = true;
            identityFile = "~/.ssh/id_ed25519";
            hostname = "192.168.100.2";
            user = "menixator";
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };
          "router" = {
            hostname = "192.168.100.1";
            user = "root";
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "${config.hush.badalchemy.sshMatchStanza}" = {
            hostname = "${config.hush.badalchemy.ip}";
            user = config.home.username;
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;

            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "icarus" = {
            hostname = "10.0.1.30";
            user = "menixator";
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "${config.hush.apollo.sshMatchStanza}" = {
            hostname = config.hush.apollo.ip;
            user = "menixator";
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;
            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "git.${hush.users.sar.domain}" = {
            identityFile = "~/.ssh/id_ed25519";
            identitiesOnly = true;

            PubkeyAuthentication = "yes";
            AddKeysToAgent = "yes";
          };

          "*" = {
            SetEnv = {
              # Use xterm-256color by default.
              TERMM = "xterm-256color";
            };

            # Refuse to try all identity keys
            # SSH will try all keys available which is really stupid . . .
            # https://words.filippo.io/ssh-whoami-filippo-io/
            PubkeyAuthentication = "no";
            IdentitiesOnly = "yes";
            AddKeysToAgent = "yes";

            # Uncomment to alleviate broken pipes on poor connections
            # or behind a proxy.
            # ServerAliveInterval = 30;
            # ServerAliveCountMax = 5;
            # TCPKeepAlive = "yes";
          };
        };
      };

      # ssh-agent
      home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/ssh-agent.socket";

      systemd.user.services.ssh-agent = {
        Unit = {
          Description = "SSH key agent";
        };

        Service = {
          Environment = [
            "SSH_AUTH_SOCK=%t/ssh-agent.socket"
            # DISPLAY required for ssh-askpass to work
            "DISPLAY=:0"
            "PATH=${pkgs.openssh}/bin"
          ];
          Type = "simple";
          ExecStart = "${pkgs.openssh}/bin/ssh-agent -D -a $SSH_AUTH_SOCK";
        };

        Install = {
          WantedBy = [ "default.target" ];
        };
      };
    };
}
