{ config, lib, ... }: {
  # Firefox hardware decoding
  programs.librewolf = {
    enable = true;

    profiles.menixator.settings =
      let
        version = config.programs.librewolf.package.version;
      in
      {
        "media.ffmpeg.vaapi.enabled" = lib.versionOlder version "137.0.0";
        "media.hardware-video-decoding.force-enabled" = lib.versionAtLeast version "137.0.0";
        "media.rdd-ffmpeg.enabled" = lib.versionOlder version "97.0.0";

        "gfx.x11-egl.force-enabled" = true;
        "widget.dmabuf.force-enabled" = true;

        # Set this to true if your GPU supports AV1.
        #
        # This can be determined by reading the output of the
        # `vainfo` command, after the driver is enabled with
        # the environment variable.
        "media.av1.enabled" = false;
      };
  };

  # https://github.com/elFarto/nvidia-vaapi-driver#environment-variables
  # Makes librewolf a little weaker but needed for h/w accel
  home.sessionVariables.MOZ_DISABLE_RDD_SANDBOX = "1";
}
