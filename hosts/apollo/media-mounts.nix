_: {

  systemd.targets.media-mounts =
    let
      services = [
        "mnt-data-overlays-media-merged.mount"
        "mnt-cosmos.mount"
      ];
    in
    {
      description = "Groups media related mounts";
      requires = services;
      after = services;
    };

}
