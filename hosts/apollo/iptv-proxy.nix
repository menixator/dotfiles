{ pkgs, ... }:
{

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

  services.nginx.resolver.ipv6 = false;
  services.nginx.resolver.addresses = [ "1.1.1.1" ];
  #services.nginx.proxyResolveWhileRunning = true;
  services.nginx.virtualHosts =
    let
      playlist =
        #hlsplaylist
        ''
          #EXTM3U
          #EXTINF:-1 tvg-id="Zeetvhd.mv" tvg-name="Zee TV HD" tvg-logo="https://8upload.com/image/67f49249ebffb/zeetvindiahilay.png" group-title="Entertainment",Zee TV HD
          http://127.0.0.1:4444/zeetv
        '';
      tuner = pkgs.writeTextDir "index.txt" playlist;
    in

    {
      "tv.example.org" = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 4444;
          }
        ];
        root = "${tuner}";

        locations."/" = {
          index = "index.txt";
        };

        extraConfig = ''
          resolver 1.1.1.1 ipv6=off;
        '';

        locations."/zeetv" = {

          proxyPass = "http://live.drmlive-02.workers.dev/zee/zeetv.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            #proxy_pass http://live.drmlive-02.workers.dev/zee/zeetv.m3u8;
            error_log /tmp/tv.log debug;
            proxy_bind 10.13.128.97;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };
      };
    };
}
