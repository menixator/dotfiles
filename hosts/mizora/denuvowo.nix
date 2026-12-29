{
  flake.aspects.nixos.mizora.denuvowo =
    { config, pkgs, ... }:
    {
      # Disable UMIP
      boot.kernelParams = [ "clearcpuid=umip" ];

      # Hypervisor
      boot.extraModulePackages = with config.boot.kernelPackages; [ cpuid-fault-emulation ];

      # Optional shell scripts to diasble and enable the hypervisor
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "enable-hypervisor" ''
          sudo modprobe -r kvm_amd kvm
          sudo modprobe cpuid_fault_emulation
        '')
        (pkgs.writeShellScriptBin "disable-hypervisor" ''
          sudo modprobe -r cpuid_fault_emulation
          sudo modprobe kvm_amd kvm
        '')
        pkgs.linuwux
      ];
    };
}
