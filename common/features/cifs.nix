{ pkgs, ... }:
{
  system.fsPackages = [ pkgs.cifs-utils ];
  boot.initrd.availableKernelModules = [
    "cifs"
    "nls_utf8"
    "hmac"
    "md4"
    "ecb"
    "des_generic"
    "sha256"
  ];
  boot.initrd.extraUtilsCommands = ''
    copy_bin_and_libs ${pkgs.cifs-utils}/sbin/mount.cifs
  '';
}
