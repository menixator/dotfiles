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
          #EXTINF:-1 tvg-id="Zeetvhd" tvg-name="Zee TV HD" tvg-logo="https://1000logos.net/wp-content/uploads/2021/12/Zee-TV-Logo.png" group-title="Entertainment",Zee TV HD
          http://127.0.0.1:4444/zeetv

          #EXTINF:-1 tvg-id="Zeetvhdplus" tvg-name="Zee TV HD +" tvg-logo="https://akamaividz2.zee5.com/image/upload/w_525,h_296,c_scale,f_webp,q_auto:eco/resources/0-9-zeetvapac/channel_list/1920x1080listc835e778d46344e68f7b58440196d598.png" group-title="Entertainment",Zee TV HD +
          http://127.0.0.1:4444/zeetvplus


          #EXTINF:-1 tvg-id="BeinSports" tvg-name="Bein Sports" tvg-logo="https://pluspng.com/img-png/bein-sports-logo-png-bein-sports-logo-vector-eps-free-img-300x145.png" group-title="Entertainment",Bein Sports
          http://127.0.0.1:4444/bein


          #EXTINF:-1 tvg-id="StarPlus" tvg-name="Star Plus" tvg-logo="https://upload.wikimedia.org/wikipedia/en/d/d7/StarPlus_Logo.png" group-title="Entertainment",Star Plus
          http://127.0.0.1:4444/starplus


          #EXTINF:-1 tvg-id="Colors" tvg-name="Colors" tvg-logo="https://img.favpng.com/7/21/6/viacom-18-logo-color-television-colors-png-favpng-7KQH4kbTqUNq5xnjqLEmPYpKW.jpg" group-title="Entertainment",Colors
          http://127.0.0.1:4444/colors


          #EXTINF:-1 tvg-id="ComedyCentralUSHD" tvg-name="Comedy Central US HD" tvg-logo="https://upload.wikimedia.org/wikipedia/commons/thumb/a/a7/Comedy_Central_2011_HD.svg/400px-Comedy_Central_2011_HD.svg.png" group-title="Entertainment",Comedy Central US HD
          http://127.0.0.1:4444/comedycentralushd


          #EXTINF:-1 tvg-id="Animax" tvg-name="Animax" tvg-logo="https://logowiki.net/wp-content/uploads/imgp/Animax-Logo-1-9626.jpg" group-title="Entertainment",Animax
          http://127.0.0.1:4444/animax


          #EXTINF:-1 tvg-id="NickAsia" tvg-name="Nick Asia" tvg-logo="https://upload.wikimedia.org/wikipedia/commons/thumb/e/e5/Nickelodeon_2023_logo_%28outline%29.svg/500px-Nickelodeon_2023_logo_%28outline%29.svg.png" group-title="Kids",Nick Asia
          http://127.0.0.1:4444/nickasia


          #EXTINF:-1 tvg-id="NickInt" tvg-name="Nick International" tvg-logo="https://upload.wikimedia.org/wikipedia/commons/1/10/Nick.svg" group-title="Kids",Nick International
          http://127.0.0.1:4444/nickint


          #EXTINF:-1 tvg-id="Kpop" tvg-name="K-Pop Channel" tvg-logo="https://upload.wikimedia.org/wikipedia/commons/e/e9/This_is_K_POP_Channel_M_Logo.png" group-title="Kids",K-Pop Channel
          http://127.0.0.1:4444/kpop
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
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/zeetvplus" = {

          proxyPass = "http://watchindia.net:8880/live/82963/72037/1970.ts.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/bein" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/starplus" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 https://cors-proxy.cooks.fyi/http://s5.alltvfree.com:8081/live/StarPlus/playlist.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/colors" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 https://cors-proxy.cooks.fyi/http://s5.alltvfree.com:8081/live/Colors/playlist.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/comedycentralushd" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 http://fl3.moveonjoy.com/Comedy_Central/index.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/animax" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 https://stream01.willfonk.com/live_playlist.m3u8?cid=BS236&r=FHD&ccode=JP&m=d0:20:20:04:35:cc&t=0d6938cb3dcf4b79848bc1753a59daf1;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/nickasia" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 https://cors-proxy.cooks.fyi/http://s5.alltvfree.com:8081/live/Nickload_480p/playlist.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/nickint" = {
          #proxyPass = "http://125.209.88.166:45793/BRN/beINSP11.stream/playlist.m3u8";
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 http://143.244.60.30/NICKELODEON/index.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };

        locations."/kpop" = {
          #proxyPass = "http://ifconfig.me";
          extraConfig = ''
            return 302 https://cc-s23bl4el34qh7.akamaized.net/v1/master/3722c60a815c199d9c0ef36c5b73da68a62b09d1/cc-s23bl4el34qh7/f4acc9ba_daae_4ed0_b836_32126cead919/hls/playlist.m3u8;
            error_log /tmp/tv.log debug;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };
      };
    };
}
