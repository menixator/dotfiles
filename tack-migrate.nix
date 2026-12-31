# nix eval -f ./tack-migrate.nix --raw
let
  flake = builtins.getFlake (builtins.getEnv "PWD");
  lib = flake.inputs.nixpkgs.lib;
  lock = "${flake.outPath}/flake.lock" |> builtins.readFile |> builtins.fromJSON;
  pkgs = import flake.inputs.nixpkgs { };
in

flake.inputs

|> lib.mapAttrs (
  k: v:
  let
    lockNode = lock.nodes."${lock.nodes.root.inputs."${k}"}";
  in
  {

    type = if v ? _type && v._type == "flake" then "flake" else "fetch";
    url =
      if lockNode.locked.type == "github" then
        (
          "gh:${lockNode.locked.owner}/${lockNode.locked.repo}"
          + lib.optionalString (lockNode.original ? ref) "/${lockNode.original.ref}"
        )
      else if lockNode.locked.type == "git" then
        "git+" + lockNode.original.url
      else
        lockNode.locked.type;

    frozen = lockNode.locked.rev;
  }
)
|> (pkgs.formats.toml { }).generate "inputs.toml"
|> builtins.readFile
