{
  flake.aspects.nixos.mizora.hwaccel =
    { pkgs, ... }:
    {
      # NVIDIA VA-API driver
      hardware.graphics = {
        enable = true;
        extraPackages = [
          pkgs.nvidia-vaapi-driver
        ];
      };

      # NVIDIA VA-API backend
      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = "nvidia";
        NVD_BACKEND = "direct";
      };

    };
}
