{ pkgs, lib, config, ... }:


let
  onevpl-intel-gpu = pkgs.callPackage ../../pkgs/onevpl-intel-gpu.nix { };
  onevpl = pkgs.callPackage ../../pkgs/onevpl.nix { };
in
{
  imports = [

    {
      nixpkgs.overlays = [
        (final: prev: {
          jellyfin-ffmpeg = prev.jellyfin-ffmpeg.overrideAttrs (finalAttrs: prevAttrs: {
            version = prevAttrs.version + "-with-libvpl";
            buildInputs = prevAttrs.buildInputs ++ [ onevpl ];
            configureFlags = (final.lib.lists.remove "--enable-libmfx" prevAttrs.configureFlags) ++ [ "--enable-libvpl" ];
          });

          jellyfin = prev.jellyfin.override {
            ffmpeg = final.jellyfin-ffmpeg;
          };
        })
      ];
    }
  ];

  nixpkgs.config.allowUnfree = true;

  hardware.opengl = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-ocl
      vaapiVdpau
      libvdpau-va-gl

      # OpenCL filter support (hardware tonemapping and subtitle burn-in)
      intel-compute-runtime
    ];
  };

  boot.initrd.kernelModules = [ "i915" ];

  # low power h/w acceleration
  boot.kernelParams = [ "i915.enable_guc=3" ];

  # install GuC/HuC firmware
  hardware.enableRedistributableFirmware = true;

  # no reason to be here
  hardware.cpu.intel.updateMicrocode = true;

  environment.variables = {
    LIBVA_DRIVER_NAME = "iHD";
    VDPAU_DRIVER = "va_gl";
    ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (with pkgs; [ onevpl-intel-gpu intel-media-sdk ]);
  };

  systemd.services.jellyfin.environment =

    let
      dataDir = "/var/lib/jellyfin";
      configDir = "/var/lib/jellyfin/config";
      logDir = "/var/lib/jellyfin/log";
    in
    {
      LIBVA_DRIVER_NAME = "iHD";
      VDPAU_DRIVER = "va_gl";
      ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (with pkgs; [ onevpl-intel-gpu intel-media-sdk ]);

      JELLYFIN_DATA_DIR = dataDir;
      JELLYFIN_CONFIG_DIR = configDir;
      JELLYFIN_CACHE_DIR = "/var/cache/jellyfin";
      JELLYFIN_LOG_DIR = logDir;

    };

  systemd.services.jellyfin.serviceConfig = {
    ExecStart = lib.mkOverride 1 "${config.services.jellyfin.package}/bin/jellyfin --datadir '${config.systemd.services.jellyfin.environment.JELLYFIN_DATA_DIR}' --cachedir '${config.systemd.services.jellyfin.environment.JELLYFIN_CACHE_DIR}' ";
    WorkingDirectory = lib.mkOverride 1 "/var/lib/jellyfin";

  };

  users.users.jellyfin.extraGroups = [ "media" ];
  services.jellyfin.enable = true;

}
