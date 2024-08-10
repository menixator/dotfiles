{ pkgs, ... }:
{
  fileSystems."/mnt/share" = {
    device = "10.42.42.1:/share";
    fsType = "nfs4";
    #options = ["nfsvers=4"];
  };
}
