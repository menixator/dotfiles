# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  ...
}:
{
  imports = [
    # Include the results of the hardware scan.
    #../modules/networking/firewall.nix
    #"${self}/modules/tproxy.nix"
    #"${self}/modules/nginx-ext.nix"
    #"${self}/modules/deploy.nix"
    #"${self}/modules/global-registry.nix"
    #../../common/features/wireshark.nix
    #./nginx-null.nix
    #./meta.nix
    #./polkit.nix
    #./sign.nix
    #./netns.nix
  ];

}
