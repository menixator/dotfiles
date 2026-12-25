{
  flake.aspects.nixos.common.wireguard-netns =
    { pkgs, ... }:
    {
      # https://mth.st/blog/nixos-wireguard-netns/

      # usage example:
      # TODO: find out what bindsTo does
      # NOTE: <namespace> cannot have dashes I think. Systemd translates them to a /
      #systemd.services.wireguard-wg-tokyo = {
      #  bindsTo = [ "netns@<namespace>.service" ];
      #  requires = [ "network-online.target" ];
      #  after = [ "netns@<namespace>.service" ];
      #};
      config.systemd.services."netns@" = {
        description = "%I network namespace";
        before = [ "network.target" ];
        path = [
          pkgs.util-linux
          pkgs.iproute2
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          PrivateNetwork = true;
          ExecStart = "${pkgs.writers.writeDash "netns-up" ''
            echo creating the namespace "$1"
            ip netns add $1
            umount /var/run/netns/$1
            mount --bind /proc/self/ns/net /var/run/netns/$1
          ''} %I";
          ExecStop = "ip netns del %I";
        };
      };
    };
}
