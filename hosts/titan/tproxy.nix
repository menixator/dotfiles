_: {
  services.tproxy = {
    enable = true;
    excludeMarks = [
      2
      3
      4
      5
      6
      7
    ];
    dummyMark = 1;

    tcp = {
      host = "127.0.0.1";
      port = 12345;
    };
    udp = {
      host = "127.0.0.1";
      port = 12345;
    };

    preRules = ''
      ip saddr 192.168.100.13 counter return
      udp dport 53 counter return
      meta l4proto udp counter return
      ip daddr 1.1.1.1 counter return
    '';
  };
}
