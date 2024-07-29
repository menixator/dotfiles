{
  pkgs,
  inputs,
  config,
  ...
}: let
in {
  #open nginx port on wireguard interface
  networking.firewall.preRefuseRules = ''
    # TODO remove me
    iifname "wg-admin" tcp dport 80 counter accept
    iifname "wg-admin" tcp dport 443 counter accept
  '';
}
