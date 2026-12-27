{
  flake.aspects.nixos.icarus.caesar =
    {
      inputs',
      config,
      self,
      ...
    }:

    let
      envFile = config.sops.secrets."caesar.env".path;
    in
    {

      sops.secrets."caesar.env" = {
        format = "dotenv";
        sopsFile = "${self}/secrets/icarus/caesar.env";
      };
      systemd.services.caesar = {

        description = "A certain restreamer";
        wantedBy = [ "multi-user.target" ];
        environment = {
          CAESAR_USE_STATIC_RECONTINUATION_PARAMS = "true";
          CAESAR_STATE_FILE = "/var/lib/caesar/state.json";
          CAESAR_BIND_ADDR = "0.0.0.0:3000";
          CAESAR_TMP_DIR = "/tmp/caesar";
        };
        serviceConfig = {
          EnvironmentFile = [ envFile ];
          Type = "simple";
          ExecStart = "${inputs'.caesar.packages.caesar}/bin/caesar";
          Restart = "on-failure";
          WorkingDirectory = "/var/lib/caesar";
          StateDirectory = "caesar";
        };
        restartIfChanged = true;
      };

      networking.firewall.interfaces.eth0.allowedTCPPorts = [ 3000 ];
    };
}
