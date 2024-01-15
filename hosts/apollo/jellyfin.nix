{ pkgs, lib, ... }: {
  imports = [ ];

  nixpkgs.config.allowUnfree = true;

  #ffmpeg -init_hw_device qsv=qs -filter_hw_device qs
  # hardware acceleration stuff
  # low power h/w acceleration
  #boot.kernelParams = [ "i915.enable_guc=3" ];

  # trying to enable linux-firmware
  hardware.enableRedistributableFirmware = true;

  #nixpkgs.config.packageOverrides = pkgs: {
  #  vaapiIntel = pkgs.vaapiIntel.override { enableHybridCodec = true; };
  #};
  hardware.opengl = {
    enable = true;
    extraPackages = with pkgs; [
      #intel-media-driver
      #vaapiIntel
      #vaapiVdpau
      #libvdpau-va-gl
      #intel-compute-runtime # OpenCL filter support (hardware tonemapping and subtitle burn-in)
    ];
  };

  environment.variables.LIBVA_DRIVER_NAME = "iHD";
  /* services.jellyfin = {
       enable = true;
      # package = pkgs.jellyfin.override {
       #  ffmpeg = pkgs.ffmpeg.override { withMfx = true; };
      # };
       openFirewall = false;
     };
     systemd.services.jellyfin.serviceConfig = {
       # allow access to GPUs for hardware transcoding
       DeviceAllow = lib.mkForce "char-drm";
       BindPaths = lib.mkForce "/dev/dri";
       # to allow restarting from web ui
       Restart = lib.mkForce "always";
       Slice = "mediaplayback.slice";
     };
  */

  # Dockerized version
  virtualisation.oci-containers.backend = "podman";
  virtualisation.oci-containers.containers."jellyfin" =
    let
      dataDir = "/mnt/data/config/jellyfin";
      configDir = "/mnt/data/config/jellyfin/config";
      logDir = "/mnt/data/config/jellyfin/log";
    in
    {
      image = "jellyfin/jellyfin:latest";
      ports = [ "127.0.0.1:8096:8096" ];
      #extraOptions = [ "--device=/dev/dri:/dev/dri" "--ip=10.88.0.2" "--add-host=host.docker.internal:127.0.0.1" ];
      extraOptions = [
        "--device=/dev/dri:/dev/dri"
        "--ip=10.88.0.2"
        "--add-host=host.docker.internal:127.0.0.1"
      ];
      volumes = [
        "${dataDir}:/var/lib/jellyfin"
        "/var/cache/jellyfin:/var/cache/jellyfin"
        "${logDir}:/var/lib/jellyfin/log"
        "${configDir}:/var/lib/jellyfin/config"
        "/mnt:/mnt"
        "/etc/localtime:/etc/localtime"
      ];
      environment = {
        JELLYFIN_DATA_DIR = "/var/lib/jellyfin";
        JELLYFIN_CONFIG_DIR = "/var/lib/jellyfin/config";
        JELLYFIN_CACHE_DIR = "/var/cache/jellyfin";
        JELLYFIN_LOG_DIR = "/var/lib/jellyfin/log";
      };
    };

  systemd.services."podman-jellyfin".aliases = [ "jellyfin.service" ];

}
