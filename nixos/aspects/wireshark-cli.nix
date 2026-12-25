_: {
  flake.aspects.nixos.common.wireshark-cli =
    { pkgs, ... }:
    {
      imports = [ ];
      # I wanted to install wireshark-cli/tshark only. Did not want the GUI at all.
      # Turns out the gui package was the one configuring  the wireshark group and
      # adding the wrapper for dumpcap. Soo, here it is.

      users.groups.wireshark = { };
      environment.systemPackages = with pkgs; [ wireshark-cli ];

      security.wrappers.dumpcap = {
        source = "${pkgs.wireshark-cli}/bin/dumpcap";
        capabilities = "cap_net_raw+p";
        owner = "root";
        group = "wireshark";
        permissions = "u+rx,g+x";
      };
    };
}
