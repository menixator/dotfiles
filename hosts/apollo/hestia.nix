{ config, ... }:
let
  mediaGid = 992;
in
{
  users.groups.media = {
    gid = mediaGid;
  };

  fileSystems."/mnt/hestia" = {
    device = "/dev/disk/by-label/HESTIA";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
    ];
  };
}
