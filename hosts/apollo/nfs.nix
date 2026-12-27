{
  flake.aspects.nixos.apollo.nfs = _: {
    #open nfs port on wireguard interface
    networking.firewall.preRefuseRules = ''
      iifname "wg-admin" tcp dport 111 counter accept
      iifname "wg-admin" tcp dport 20048 counter accept
      iifname "wg-admin" tcp dport 2049 counter accept
    '';

    # https://unix.stackexchange.com/q/438939
    #TODO: ID mapping
    # Requires Kerberos to work for write operations
    #boot.extraModprobeConfig = ''
    #  options nfsd nfs4_disable_idmapping=N
    #'';
    services.nfs.server = {
      enable = true;
      exports = ''
        /exports        10.42.42.0/24(rw,sync,crossmnt,fsid=0)
        /exports/share        10.42.42.0/24(rw,sync)
      '';
    };
  };
}
