{ pkgs, nushell, ... }:

let
  writer =
    pkgs.writeText "manifest-writer.nu"
      # nu
      ''
        let hub = open .index.json

        def decode_base64 [] {
          if ($in | is-empty) {
            return null
          }

          $in | decode base64 | decode 
        }

        def transform [$type: string] {
          $in | transpose key value | each { |item|
            let object = $item.value;

            $object 
              | insert namespace $item.key
              | upsert long_description? { decode_base64 }
            #| upsert content? { decode_base64 | do { if $in == null { null } else { $in | from yaml } } }
              | insert type $type
          }
        }


        let repo = $hub | transpose type repo | each {|row|
          [
            $row.type 
            (
              $row.repo | each { 
                transform $row.type
                | each { [$in.namespace $in] } 
                | into record
              }
            )
          ]
        } | into record

        $repo | to json | save $env.out
      '';
in

pkgs.stdenvNoCC.mkDerivation {
  name = "crowdsec-manifest.json";
  src = pkgs.crowdsec-hub;

  buildInputs = [ nushell ];

  buildPhase = ''
    nu ${writer}
  '';
}
