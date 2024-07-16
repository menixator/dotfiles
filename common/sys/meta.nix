{ self, lib, pkgs, ... }: {

  system.configurationRevision = self.rev;

  environment.etc."meta" =


    let
      flakeLastModified = builtins.toString self.lastModified;
      iso8601Timestamp = lib.readFile "${pkgs.runCommand "timestamp" {} "echo -n `date -d @${flakeLastModified} +%Y-%m-%dT%H:%M:%S%:z` > $out"}";
    in
    {
      text = ''
        FLAKE_REVISION: ${self.rev} 
        FLAKE_LAST_MODIFIED: ${iso8601Timestamp}
      '';
    };
}
