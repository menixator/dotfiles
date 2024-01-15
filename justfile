update:
      nix flake update

build what:
      just build-{{what}}


build-all: build-sys build-home



build-sys:
      sudo nixos-rebuild switch --flake .

build-home:
      home-manager switch --flake . --dry-run 1>/dev/null
      home-manager switch --flake .


clean what:
      just clean-{{what}}


clean-all: clean-sys clean-home

clean-sys:
      nix-env --delete-generations +1
      sudo nix store gc -vvv


fmt:
      nix fmt
clean-home:
      #!/usr/bin/env sh
      GENERATIONS_TO_DELETE=$(home-manager generations| tail -n +2 | cut -c23- | cut -d "-" -f1  | tr -s '\n' ' ')
      if [[ "$GENERATIONS_TO_DELETE" != "" ]]; then
         home-manager remove-generations $GENERATIONS_TO_DELETE
         sudo nix store gc -vvv
      else
         echo No other home-manager generations exist. Doing nothing.
      fi


