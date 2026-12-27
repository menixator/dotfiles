{
  flake.aspects.nixos.apollo.prioritise-ipv4 = _: {
    # prioritize ipv4 over ipv6
    #https://weblog.lkiesow.de/20220311-make-linux-prefer-ipv4.html
    environment.etc."gai.conf".text = ''
      label  ::1/128       0
      label  ::/0          1
      label  2002::/16     2
      label ::/96          3
      label ::ffff:0:0/96  4
      # this is ipv4. It has lower priority than ipv6
      precedence ::/96          20
      # ipv6
      precedence  ::1/128       50
      precedence  2002::/16     30
      precedence  ::/0          40
      precedence ::ffff:0:0/96  100
    '';
  };
}
