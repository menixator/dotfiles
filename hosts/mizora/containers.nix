{
  flake.aspects.nixos.mizora.containers = _: {
    virtualisation.podman = {
      enable = true;
      defaultNetwork.settings = {
        # Required for container networking to be able to use names.
        dns_enabled = true;
      };
    };
    virtualisation.containers.containersConf.settings.containers = {
      # Default way to to create a cgroup namespace for the container
      # Options are:
      # `private` Create private Cgroup Namespace for the container.
      # `host`    Share host Cgroup Namespace with the container.
      #
      cgroupns = "private";

      # Control container cgroup configuration
      # Determines  whether  the  container will create CGroups.
      # Options are:
      # `enabled`   Enable cgroup support within container
      # `disabled`  Disable cgroup support, will inherit cgroups from parent
      # `no-conmon` Do not create a cgroup dedicated to conmon.
      #
      cgroups = "enabled";
      # Cgroup management implementation used for the runtime.
      # Valid options "systemd" or "cgroupfs"
      #
      cgroup_manager = "systemd";
    };
    virtualisation.oci-containers.backend = "podman";
  };
}
