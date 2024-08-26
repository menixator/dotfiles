{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  fqdn = "jellyfin.${config.hush.secondarySLD}";
  host = "127.0.0.1";
  # Can only be changed through UI.
  port = 8096;
  addr = "${host}:${toString port}";

  jellyfin-ffmpeg-overlay = _final: prev: {
    jellyfin-ffmpeg = prev.jellyfin-ffmpeg.override {
      ffmpeg_6-full = prev.ffmpeg_6-full.override {
        withMfx = false;
        withVpl = true;
      };
    };
  };
  unstable = import inputs.jellyfin-nixpkgs-pin {
    system = "x86_64-linux";
    config.allowUnfree = true;
    overlays = [ jellyfin-ffmpeg-overlay ];
  };
in
{
  # TODO: organize this
  /*
      imports = [
      (import "${self}/overlays/jellyfin.nix")
    ];
  */

  nixpkgs.config.allowUnfree = true;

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
      proxyPass = "http://${addr}";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Protocol $scheme;
        proxy_set_header X-Forwarded-Host $http_host;

        # Disable buffering when the nginx proxy gets very resource heavy upon streaming
        proxy_buffering off;
      '';
    };
    locations."/socket" = {
      # Proxy Jellyfin Websockets traffic
      proxyPass = "http://${addr}";
      extraConfig = ''
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Forwarded-Protocol $scheme;
        proxy_set_header X-Forwarded-Host $http_host;
      '';
    };
    /*
      locations."/web/" = {
            proxyPass = "http://${addr}";
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Protocol $scheme;
              proxy_set_header X-Forwarded-Host $http_host;
            '';
          };
    */
    extraConfig = ''
      client_max_body_size 20M;
      add_header X-XSS-Protection "1; mode=block";
      add_header X-Content-Type-Options "nosniff";
      add_header Strict-Transport-Security "max-age=31536000" always;
      ssl_stapling on;
      ssl_stapling_verify on;
      access_log /var/log/nginx/access.log;
      error_log /var/log/nginx/error.log;
      set_real_ip_from 127.0.0.1;
      real_ip_header X-Forwarded-For;
    '';
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  hardware.opengl = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-ocl
      vaapiVdpau
      libvdpau-va-gl
      unstable.vpl-gpu-rt

      # OpenCL filter support (hardware tonemapping and subtitle burn-in)
      intel-compute-runtime
    ];
  };

  boot.initrd.kernelModules = [ "i915" ];

  # low power h/w acceleration
  boot.kernelParams = [ "i915.enable_guc=3" ];

  # install GuC/HuC firmware
  hardware.enableRedistributableFirmware = true;

  # no reason to be here
  hardware.cpu.intel.updateMicrocode = true;

  environment.variables = {
    LIBVA_DRIVER_NAME = "iHD";
    VDPAU_DRIVER = "va_gl";
    ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (
      with pkgs;
      [
        unstable.vpl-gpu-rt
        intel-media-sdk
      ]
    );
  };

  systemd.services.jellyfin.environment =
    let
      dataDir = "/var/lib/jellyfin";
      configDir = "/var/lib/jellyfin/config";
      logDir = "/var/lib/jellyfin/log";
    in
    {
      LIBVA_DRIVER_NAME = "iHD";
      VDPAU_DRIVER = "va_gl";
      ONEVPL_SEARCH_PATH = lib.strings.makeLibraryPath (
        with pkgs;
        [
          unstable.vpl-gpu-rt
          intel-media-sdk
        ]
      );

      JELLYFIN_DATA_DIR = dataDir;
      JELLYFIN_CONFIG_DIR = configDir;
      JELLYFIN_CACHE_DIR = "/var/cache/jellyfin";
      JELLYFIN_LOG_DIR = logDir;
    };

  systemd.services.jellyfin.serviceConfig = {
    ExecStart =
      lib.mkOverride 1
        "${config.services.jellyfin.package}/bin/jellyfin --datadir '${config.systemd.services.jellyfin.environment.JELLYFIN_DATA_DIR}' --cachedir '${config.systemd.services.jellyfin.environment.JELLYFIN_CACHE_DIR}' ";
    WorkingDirectory = lib.mkOverride 1 "/var/lib/jellyfin";

    # Needed so that the bindpath destination folder is not created in the host
    TemporaryFileSystem = "/mnt:mode=0775";
    BindPaths = [ "/mnt/data/overlays/media/merged:/mnt/rclone/media" ];
  };

  users.users.jellyfin.extraGroups = [ "media" ];
  users.users.jellyfin.uid = 999;

  services.jellyfin = {
    enable = true;
    package = unstable.jellyfin;
  };
}
