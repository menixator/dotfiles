{ ... }:
{
  # Lets not tax the pi so much
  services.journald.extraConfig =
    # configuration
    ''
      Storage = volatile
      RuntimeMaxFileSize = 10M;
    '';
}
