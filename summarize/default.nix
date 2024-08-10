(
  nixosSystem:
  let
    mkIf = b: v: if b then v else null;
    derivationToName = drv: drv.name;
    derivationToVersion = drv: drv.version;
    derivationsToName = map (v: v.name);

    cfg = nixosSystem.config;

    fetchProp = value: propName: if value ? "${propName}" then value."${propName}" else null;
  in
  {
    hostname = cfg.networking.hostName;
    system.nixos = cfg.system.nixos;

    # linux kernel information
    kernel.version = cfg.boot.kernelPackages.kernel.version;
    kernel.args = cfg.boot.kernelParams;
    kernel.modules.blacklisted = cfg.boot.blacklistedKernelModules;
    kernel.modules.extra = map (v: v.name) cfg.boot.extraModulePackages;
    kernel.modules.base = cfg.boot.kernelModules;

    nvidia.driverVersion = cfg.hardware.nvidia.package.version;
    nvidia.prime =
      let
        prime = cfg.hardware.nvidia.prime;
      in
      mkIf (
        prime.sync.enable || prime.offload.enable || prime.reverseSync.enable
      ) cfg.hardware.nvidia.prime;
    nvidia.inferredPrimeMode =
      let
        prime = cfg.hardware.nvidia.prime;
      in
      mkIf (prime.sync.enable || prime.offload.enable || prime.reverseSync.enable) (
        if prime.sync.enable then
          "Sync"
        else if prime.offload.enable then
          "Offload"
        else if prime.reverseSync.enable then
          "ReverseSync"
        else
          "<unknown>"
      );

    hwAccel.openglPackages = derivationsToName cfg.hardware.opengl.extraPackages;

    security.acme.certs = cfg.security.acme.certs;

    hwAccel.env =
      let
        env = cfg.environment.variables;
      in
      {
        LIBVA_DRIVER_NAME = fetchProp env "LIBVA_DRIVER_NAME";
        VDPAU_DRIVER = fetchProp env "VDPAU_DRIVER";
        ONEVPL_SEARCH_PATH = fetchProp env "ONEVPL_SEARCH_PATH";
      };

    hwAccel.sessionVariables =
      let
        env = cfg.environment.sessionVariables;
      in
      {
        LIBVA_DRIVER_NAME = fetchProp env "LIBVA_DRIVER_NAME";
        VDPAU_DRIVER = fetchProp env "VDPAU_DRIVER";
        ONEVPL_SEARCH_PATH = fetchProp env "ONEVPL_SEARCH_PATH";
      };

    xserver.videoDrivers = cfg.services.xserver.videoDrivers;
  }
)
