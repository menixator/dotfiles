{
  flake.aspects.nixos.mizora.graphics =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    {
      boot.initrd.kernelModules = [
        "nvidia"
        "nvidia_modeset"
        "nvidia_uvm"
        "nvidia_drm"
      ];

      boot.kernelParams = [
        # Force the virtual console to fb1 ( nvidia )
        "fbcon=map:1"
      ];

      hardware.graphics.enable = true;
      services.xserver.videoDrivers = [
        "nvidia"
        "amdgpu"
      ];

      #  https://wiki.archlinux.org/title/NVIDIA/Tips_and_tricks#Dynamic_Boost
      #  Dynamic Boost is a system-wide power controller which manages GPU and CPU
      #    power, according to the workload on the system. It can particularly
      #    improve performance in GPU-bound applications by raising the power limit
      #    accordingly.
      #  The main requirement is laptops with Ampere (or newer) GPUs.

      # https://wiki.archlinux.org/title/NVIDIA_Optimus#Low_power_usage_(TDP)
      hardware.nvidia.dynamicBoost.enable = true;
      hardware.nvidia.modesetting.enable = true;
      hardware.nvidia.prime.offload.enableOffloadCmd = true;

      hardware.nvidia.open = true; # see the note above
      hardware.nvidia.prime = {
        nvidiaBusId = "PCI:1:0:0";
        amdgpuBusId = "PCI:6:0:0"; # If you have an AMD iGPU
      };

      # doesn't boot with just powerManagement enabled
      hardware.nvidia.powerManagement.enable = true;
      # crashes with finegrained enabled
      hardware.nvidia.powerManagement.finegrained = true;

      hardware.nvidia.prime.allowExternalGpu = true;
      hardware.nvidia.prime.reverseSync.enable = true;

      # Set up a udev rule to create named symlinks for the pci paths.
      #
      # This is necessary because wlroots splits the DRM_DEVICES on
      # `:`, which is part of the pci path.
      services.udev.packages =
        let
          pciPath =
            xorgBusId:
            let
              components = lib.drop 1 (lib.splitString ":" xorgBusId);
              toHex = i: lib.toLower (lib.toHexString (lib.toInt i));

              domain = "0000"; # Apparently the domain is practically always set to 0000
              bus = lib.fixedWidthString 2 "0" (toHex (builtins.elemAt components 0));
              device = lib.fixedWidthString 2 "0" (toHex (builtins.elemAt components 1));
              function = builtins.elemAt components 2; # The function is supposedly a decimal number
            in
            "dri/by-path/pci-${domain}:${bus}:${device}.${function}-card";

          pCfg = config.hardware.nvidia.prime;
          igpuPath = pciPath (if pCfg.intelBusId != "" then pCfg.intelBusId else pCfg.amdgpuBusId);
          dgpuPath = pciPath pCfg.nvidiaBusId;
        in
        lib.singleton (
          pkgs.writeTextDir "lib/udev/rules.d/61-gpu-offload.rules" ''
            SYMLINK=="${igpuPath}", SYMLINK+="dri/igpu1"
            SYMLINK=="${dgpuPath}", SYMLINK+="dri/dgpu1"
          ''
        );

      environment.variables.KWIN_DRM_DEVICES = "/dev/dri/igpu1:/dev/dri/dgpu1";

    };
}
