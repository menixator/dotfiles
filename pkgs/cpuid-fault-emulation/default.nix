{ inputs, ... }:
{

  perSystem = { pkgs, ... }: {
    overlayAttrs = {
      linuxKernel = pkgs.linuxKernel // {
        packagesFor =
          kernel:
          (pkgs.linuxKernel.packagesFor kernel).extend (
            lpFinal: _lpPrev: {
              cpuid-fault-emulation = lpFinal.callPackage inputs.self.linuxPackages.cpuid-fault-emulation { };
            }
          );
      };
    };
  };

  flake.linuxPackages.cpuid-fault-emulation =
    {
      stdenv,
      kernel,
      kernelModuleMakeFlags,
    }:

    stdenv.mkDerivation {
      pname = "cpuid_fault_emulation";
      version = "0.1";

      src = ./.;

      nativeBuildInputs = kernel.moduleBuildDependencies;
      hardeningDisable = [
        "pic"
        "format"
      ];

      makeFlags = kernelModuleMakeFlags ++ [
        "KERNEL=${kernel.modDirVersion}"
        "INSTALL_MOD_PATH=${placeholder "out"}"
      ];

      buildFlags = [
        "-C"
        "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
        "M=$(PWD)"
      ];

      installTargets = [ "modules_install" ];
      installFlags = [
        "-C"
        "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
        "M=$(PWD)"
      ];

      meta.platforms = [ "x86_64-linux" ];
    };
}
