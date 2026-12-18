{
  flake.aspects.nixos.polkit = {
    security.polkit.extraConfig =
      #javascript
      ''
        polkit.addRule(function(action, subject) {
           if (action.id == "org.freedesktop.systemd1.manage-units" ) {
               return polkit.Result.NO;
           }
         });
      '';
  };
}
