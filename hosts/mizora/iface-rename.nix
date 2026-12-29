{
  flake.aspects.nixos.mizora.iface-rename =
    { lib, ... }:
    {

      services.udev.extraRules =
        let
          nameMap = {
            eth = "90:2e:16:ef:0f:db";
            wifi = "e0:0a:f6:35:3f:7d";
            hub = "00:e0:4c:68:01:be";
          };
        in
        lib.pipe nameMap [
          (lib.mapAttrsToList (iface: mac: ''SUBSYSTEM=="net", ATTR{address}=="${mac}" NAME="${iface}"''))

          (lib.concatStringsSep "\n")
        ];
    };
}
