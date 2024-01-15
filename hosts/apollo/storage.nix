{ ... }: {
  sops.secrets."apollo_storage/privkey" = {
    format = "yaml";
    sopsFile = ../../secrets/apollo_storage.yaml;
  };

  sops.secrets."apollo_storage/pubkey" = {
    format = "yaml";
    sopsFile = ../../secrets/apollo_storage.yaml;
  };
}
