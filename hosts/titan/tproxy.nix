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
      udp dport 53 meta mark set 2 counter return
      ip daddr 1.1.1.1 counter meta mark set 2 return
      ip daddr 104.16.248.249 meta mark set 2 counter return
      ip daddr 104.16.249.249 meta mark set 2 counter return
      meta l4proto udp counter meta mark set 3 return
      ip daddr 104.16.249.249 meta mark set 2 counter return
      meta skuid 60 meta mark set 6 counter return
    '';
  };
}
