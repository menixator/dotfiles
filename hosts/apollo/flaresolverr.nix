_: {
  services.flaresolverr = {
    enable = true;
    port = 8191;
  };

  # the module has no option for the listen address and flaresolverr defaults
  # to 0.0.0.0
  systemd.services.flaresolverr.environment = {
    LOG_LEVEL = "info";
    HOST = "127.0.0.1";
  };
}
