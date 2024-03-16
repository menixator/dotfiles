{ pkgs, ... }: {


  hardware.opengl = {

    enable = true;
    driSupport = true;
    driSupport32Bit = true;
    extraPackages = with pkgs; [

      vaapiIntel
      intel-vaapi-driver
      libvdpau-va-gl
      #intel-media-driver
    ];


  };

  # allows nvidia unsuspend to work.
  boot.kernelParams = [ "nvidia.NVreg_PreserveVideoMemoryAllocations=1"  "nvidia.NVreg_TemporaryFilePath=/var/suspend"];



  environment.systemPackages = with pkgs; [
    libva-utils
    vdpauinfo
    intel-gpu-tools
    glxinfo
  ];

  #hardware.opengl.extraPackages32 = with pkgs.pkgsi686Linux; [ vaapiIntel ];

  environment.variables.LIBVA_DRIVER_NAME = "iHD";
  environment.variables.VDPAU_DRIVER = "va_gl";

}
