{
  flake.modules.nixos.meta =
    {
      self,
      lib,
      pkgs,
      config,
      ...
    }:
    {
      system.configurationRevision = self.rev or self.dirtyRev;

      environment.etc."meta" =
        let
          flakeLastModified = builtins.toString self.lastModified;
          iso8601Timestamp = lib.readFile "${pkgs.runCommand "timestamp" { }
            "echo -n `TZ=${config.time.timeZone} date -d @${flakeLastModified} +%Y-%m-%dT%H:%M:%S%:z` > $out"
          }";
        in
        {
          text = ''
            flake revision: ${self.rev or self.dirtyRev}
            flast last commit date: ${iso8601Timestamp}
          '';
        };
    };
}
