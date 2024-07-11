{ self, ... }: {
  sops.secrets."apollo_storage/privkey" = {
    format = "yaml";
    sopsFile = "${self}/secrets/apollo_storage.yaml";
  };

  sops.secrets."apollo_storage/pubkey" = {
    format = "yaml";
    sopsFile = "${self}/secrets/apollo_storage.yaml";
  };
}
