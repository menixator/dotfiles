{
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [
    "nvidia"
    "amdgpu"
  ];
  hardware.nvidia.open = true; # see the note above
  hardware.nvidia.prime = {
    nvidiaBusId = "PCI:1:0:0";
    amdgpuBusId = "PCI:6:0:0"; # If you have an AMD iGPU
  };

  hardware.nvidia.prime.offload = {
    enable = true;
    enableOffloadCmd = true;
  };
}
