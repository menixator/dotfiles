{
  disko.devices = {
    disk = {
      SYSTEM = {
        type = "disk";
        device = "/dev/nvme1n1";
        content = {
          type = "gpt";
          partitions = {
            CRY_DATA = {
              size = "100%";
              label = "CRY_DATA";
              content = {
                type = "luks";
                name = "DATA";
                # disable settings.keyFile if you want to use interactive password entry
                #passwordFile = "/tmp/secret.key"; # Interactive
                settings = {
                  allowDiscards = true;
                  keyFile = "/run/media/menixator/seagate/installation/keys/secondary.key";
                  #keyFile = "/keys/root.key";
                  preOpenCommands = ''
                    mkdir /keys
                    mount /dev/mapper/KEYSTORE /keys -o compress=zstd -o noatime 
                  '';
                  postOpenCommands = ''
                    umount /keys
                    rmdir /keys
                  '';
                };
                #additionalKeyFiles = [ "/tmp/additionalSecret.key" ];
                content = {
                  type = "btrfs";
                  extraArgs = [
                    "-f"
                    "-L"
                    "DATA"
                  ];
                  subvolumes = {
                    "/projects" = {
                      mountpoint = "/projects";
                      mountOptions = [
                        "compress=zstd"
                      ];
                    };
                    "/games" = {
                      mountpoint = "/games";
                      mountOptions = [
                        "compress=zstd"
                      ];
                    };
                    "/storage" = {
                      mountpoint = "/";
                      mountOptions = [
                        "compress=zstd"
                      ];
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
