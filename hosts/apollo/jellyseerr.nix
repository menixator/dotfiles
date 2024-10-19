{
  pkgs,
  self,
  config,
  ...
}:
let
  fqdn = "request.${config.hush.secondarySLD}";
  host = "127.0.0.1";
  port = 5055;
in
{
  imports = [ "${self}/modules/jellyseerr.nix" ];

  services.jellyseerr = {
    enable = true;
    openFirewall = false;
    #package = pkgs.callPackage (import "${self}/pkgs/jellyseerr.nix") { };
    package = pkgs.callPackage (import "${self}/pkgs/jellyseerr.nix") {
    node-pre-gyp = pkgs.nodePackages.node-pre-gyp;
    };
    inherit port;
  };

  /*
        nixpkgs.overlays = [
      (self: super: {
        jellyseerr = super.jellyseerr.overrideAttrs (old: {
          src = super.fetchFromGitHub {
            owner = "fallenbagel";
            repo = "jellyseerr";
            rev = "eee9a025d246c72bcd3aca753d9e49c1f8f064ea";
            hash = "sha256-pBBm3IjTRzOhEz7/0qrvs8TQPdoHpfZT0OKK0wjUDHY=";
          };
        });
      })
    ];
  */

  security.acme.secondaryEntries = [
    {
      inherit fqdn;
      publicized = true;
    }
  ];

  services.nginx.virtualHosts."${fqdn}" = {
    listenAddresses = [
      host
      config.hush.apollo.ip
    ];
    forceSSL = true;
    useACMEHost = fqdn;
    locations."/" = {
      proxyPass = "http://${host}:${toString port}";
      extraConfig = ''
        proxy_set_header Referer $http_referer;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Real-Port $remote_port;
        proxy_set_header X-Forwarded-Host $host:$remote_port;
        proxy_set_header X-Forwarded-Server $host;
        proxy_set_header X-Forwarded-Port $remote_port;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
      '';
    };
  };

  sops.secrets."seerr_route/jellyseer_api_key" = {
    format = "yaml";
    sopsFile = "${self}/secrets/seerr_route.yaml";
  };

  systemd.services.seerr-route =
    let
      jellyseerApiKeyFile = config.sops.secrets."seerr_route/jellyseer_api_key".path;
      port = 5001;
      serviceScript =
        (pkgs.writers.writePython3Bin "seerr-route"
          {
            libraries = with pkgs.python3Packages; [
              requests
              flask
              waitress
            ];
          }
          ''
            import requests
            from flask import Flask, request
            from waitress import serve

            app = Flask(__name__)

            JELLYSEERR_ENDPOINT = "http://127.0.0.1:5055"
            JELLYSEERR_API_KEY_FILE = "${jellyseerApiKeyFile}"


            with open(JELLYSEERR_API_KEY_FILE, 'r') as file:
                JELLYSEERR_API_KEY = file.read()


            @app.route('/webhook', methods=['POST'])
            def handle_request():
                request_data = request.get_json()
                process_request(request_data)
                return ('success', 202)


            def process_request(request_data):
                request_id = request_data['requestID']
                media_tmdbid = request_data['mediaId']
                media_type = request_data['mediaType']
                print(request_id)
                seasons = None
                if 'extra' in request_data:
                    for item in request_data['extra']:
                        if item['name'] == 'Requested Seasons':
                            seasons = item['value']
                            break
                print(seasons)
                get_url = (
                  f'{JELLYSEERR_ENDPOINT}/api/v1/{media_type}'
                  f'/{media_tmdbid}?language=en'
                )
                headers = {
                    'accept': 'application/json',
                    'X-Api-Key': JELLYSEERR_API_KEY
                }

                response = requests.get(get_url, headers=headers)
                response_data = response.json()
                print(response_data)

                put_data = None
                if media_type == 'movie':
                    if any(g['name'] == 'Animation' for g in response_data['genres']):
                        if any(k['name'] == 'anime' for k in response_data['keywords']):
                            put_data = {
                                "mediaType": media_type,
                                "rootFolder": "/mnt/rclone/media/Animemovies"
                            }
                        else:
                            put_data = {
                                "mediaType": media_type,
                                "rootFolder": "/mnt/rclone/media/Cartoon"
                            }
                    elif any(g['name'] == 'Documentary' for g in response_data['genres']):
                        put_data = {
                            "mediaType": media_type,
                            "rootFolder": "/mnt/rclone/media/documentary"
                        }
                elif media_type == 'tv':
                    seasons = [int(season) for season in seasons.split(',')]
                    if any(g['name'] == 'Animation' for g in response_data['genres']) and \
                       not any(k['name'] == 'anime' for k in response_data['keywords']):
                        put_data = {
                            "mediaType": media_type,
                            "seasons": seasons,
                            "rootFolder": "/mnt/rclone/media/Animatedseries"
                        }
                    elif any(g['name'] == 'Documentary' for g in response_data['genres']):
                        put_data = {
                            "mediaType": media_type,
                            "seasons": seasons,
                            "rootFolder": "/mnt/rclone/media/documentary"
                        }
                    elif any(g['name'] == 'Reality' for g in response_data['genres']):
                        put_data = {
                            "mediaType": media_type,
                            "seasons": seasons,
                            "rootFolder": "/mnt/rclone/media/reality"
                        }

                put_url = f'{JELLYSEERR_ENDPOINT}/api/v1/request/{request_id}'
                headers = {
                    'accept': 'application/json',
                    'X-Api-Key': JELLYSEERR_API_KEY,
                    'Content-Type': 'application/json'
                    }

                if put_data:
                    print(put_data)
                    requests.put(put_url, headers=headers, json=put_data)

                if response.status_code != 200:
                    raise Exception(f'Error sending message to ntfy: {response.content}')
                else:
                    print("Success, 200")


            if __name__ == '__main__':
                serve(app, host='0.0.0.0', port='${toString port}')
          ''
        )
        // {
          check = null;
        };
    in
    {
      description = "Webhook service to change root folders";
      after = [ "jellyseerr.service" ];
      script = ''
        ${serviceScript}/bin/seerr-route
      '';
      serviceConfig = {
        Type = "simple";
        TimoutStartSec = 0;
        Restart = "on-failure";
        RestartSec = 5;
      };
      wantedBy = [ "multi-user.target" ];
    };
}
