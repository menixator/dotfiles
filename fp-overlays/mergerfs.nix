# FIXME: unnecessary now maybe? This was added because there was a bug in
# mergerfs and we needed to use the latest version
{
  perSystem = { inputs', ... }: {
    overlayAttrs = {
      inherit (inputs'.bleeding.legacyPackages) mergerfs;
    };
  };
}
