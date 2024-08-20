_: {

  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", ATTR{address}=="f2:3c:94:fb:e9:30" NAME="eth"
  '';
}
