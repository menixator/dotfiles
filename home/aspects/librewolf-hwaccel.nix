{
  flake.aspects.home.common.librewolf-hwaccel =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      librewolf-nvidia = pkgs.symlinkJoin {
        pname = "librewolf-nvidia";
        inherit (config.programs.librewolf.finalPackage) version meta;
        paths = [ config.programs.librewolf.finalPackage ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/librewolf \
            --unset DISPLAY \
            --set __NV_PRIME_RENDER_OFFLOAD 1 \
            --set __NV_PRIME_RENDER_OFFLOAD_PROVIDER NVIDIA-G0 \
            --set __GLX_VENDOR_LIBRARY_NAME nvidia \
            --set __VK_LAYER_NV_optimus NVIDIA_only
        '';
      };
    in
    {
      # Firefox hardware decoding
      programs.librewolf = {
        enable = true;
        configPath = ".config/librewolf";
        profiles.menixator.settings =
          let
            version = config.programs.librewolf.package.version;
          in
          {

            #"media.ffmpeg.vaapi.enabled" = lib.versionOlder version "137.0.0";
            "media.hardware-video-decoding.force-enabled" = lib.versionAtLeast version "137.0.0";
            #"media.rdd-ffmpeg.enabled" = lib.versionOlder version "97.0.0";

            ##"gfx.x11-egl.force-enabled" = true;
            ##"widget.dmabuf.force-enabled" = true;

            # Set this to true if your GPU supports AV1.
            #
            # This can be determined by reading the output of the
            # `vainfo` command, after the driver is enabled with
            # the environment variable.
            "media.av1.enabled" = true;
          };
      };
      home.sessionVariables = {

        # https://github.com/elFarto/nvidia-vaapi-driver#environment-variables
        # Makes librewolf a little weaker but needed for h/w accel
        MOZ_DISABLE_RDD_SANDBOX = "1";
        MOZ_ENABLE_WAYLAND = "1";
        MOZ_DRM_DEVICE = "/dev/dri/dgpu1";
        EGL_PLATFORM = "wayland";
        VDPAU_DRIVER = "nvidia";
      };
      home.packages = [
        (lib.hiPrio librewolf-nvidia)
      ];
    };
}
