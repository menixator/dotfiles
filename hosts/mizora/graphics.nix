{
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

  hardware.nvidia.open = true; # see the note above
  hardware.nvidia.prime = {
    nvidiaBusId = "PCI:1:0:0";
    amdgpuBusId = "PCI:6:0:0"; # If you have an AMD iGPU
  };

  # doesn't boot with just powerManagement enabled
  #hardware.nvidia.powerManagement.enable = true;
  # crashes with finegrained enabled
  #hardware.nvidia.powerManagement.finegrained = true;

  hardware.nvidia.prime.offload = {
    enable = true;
    enableOffloadCmd = true;
  };
}
