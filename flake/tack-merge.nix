inputs: pins:
let
  lib = inputs.nixpkgs.lib;
  clobberedInputs = lib.lists.intersectLists (lib.attrsets.attrNames inputs) (
    lib.attrsets.attrNames pins
  );
  prettyList = clobberedInputs |> lib.strings.concatMapStrings (input: "\n - ${input}");
in
lib.warnIf (
  (builtins.length clobberedInputs) > 0
) "Some flake inputs are being cloberred. ${prettyList}" (inputs // pins)
