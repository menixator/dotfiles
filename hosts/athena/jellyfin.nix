{ config, lib, pkgs, import', ... }:

let
  intelDriverVersion = "iHD";
  oneVPL-intel-gpu = pkgs.callPackage (import' /pkgs/onevpl-intel-gpu.nix) { };
  oneVPL = pkgs.callPackage (import' /pkgs/./onevpl.nix) { };
in
{
  imports =
    [

      {
        nixpkgs.overlays = [
          (final: prev: {
            jellyfin-ffmpeg = final.ffmpeg_6-full.overrideAttrs (finalAttrs: prevAttrs: {
              src = final.fetchFromGitHub {
                owner = "jellyfin";
                repo = "jellyfin-ffmpeg";
                rev = "v6.0-4";
                sha256 = "sha256-o0D/GWbSoy5onbYG29wTbpZ8z4sZ2s1WclGCXRMSekA=";
              };

              version = "custom";
              buildInputs = prevAttrs.buildInputs ++ [ oneVPL ];
              configureFlags = (final.lib.lists.remove "--enable-libmfx" prevAttrs.configureFlags) ++ [ "--enable-libvpl" ];
            });

            jellyfin = prev.jellyfin.override {
              ffmpeg = final.jellyfin-ffmpeg;
            };
          })
        ];
      }
    ];
  # https://jellyfin.org/docs/general/aministration/hardware-acceleration/intel/#linux-setups

  hardware.opengl = {
    enable = true;
    extraPackages = with pkgs; [
      (if intelDriverVersion == "iHD" then intel-media-driver else intel-vaapi-driver)
      intel-ocl
      vaapiVdpau
      libvdpau-va-gl

      #intel-compute-runtime # OpenCL filter support (hardware tonemapping and subtitle burn-in)
    ];
  };

  boot.initrd.kernelModules = [ "i915" ];
  environment.variables = {
    LIBVA_DRIVER_NAME = if intelDriverVersion == "iHD" then "iHD" else "i965";
    VDPAU_DRIVER = "va_gl";
    ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (with pkgs; [ oneVPL-intel-gpu intel-media-sdk ]);
  };

  systemd.services.jellyfin.environment = {
    LIBVA_DRIVER_NAME = if intelDriverVersion == "iHD" then "iHD" else "i965";
    VDPAU_DRIVER = "va_gl";
    ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (with pkgs; [ oneVPL-intel-gpu intel-media-sdk ]);
  };
  #users.users."${config.services.jellyfin.user}".extraGroups = [ "render" ];
  #services.jellyfin.enable = true;

  # NOTE(jpr): useful debugging tools you can enable
  environment.systemPackages = [
    pkgs.pciutils
    pkgs.libva-utils
    pkgs.intel-gpu-tools
    pkgs.jellyfin-ffmpeg
  ];
}
