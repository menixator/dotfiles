{ pkgs, ... }:
{

  services.nginx.virtualHosts =
    let
      playlist =
        #hlsplaylist
        ''
          #EXTM3U
          #EXTINF:-1 tvg-id="Zeetvhd.mv" tvg-name="Zee TV HD" tvg-logo="https://8upload.com/image/67f49249ebffb/zeetvindiahilay.png" group-title="Entertainment",Zee TV HD
          http://badalchemy.u.example.org/zeetv
        '';
      tuner = pkgs.writeTextDir "index.txt" playlist;
    in

    {
      "tv.example.org" = {
        listen = [
          {
            addr = "localhost";
            port = 4444;
          }
        ];
        root = "${tuner}";

        locations."/" = {
          index = "index.txt";
        };

        locations."/zeetv" = {

          proxyPass = "http://live.drmlive-02.workers.dev/zee/zeetv.m3u8";
          extraConfig = ''
            proxy_bind 10.13.14.37;
          '';
          #proxyPass = "http://localhost:1234/zee/zeetv.m3u8";
        };
      };
    };
}
