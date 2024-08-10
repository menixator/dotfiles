update:
      nix flake update

build what:
      just build-{{what}}


build-all: build-sys build-home

generate-meta:
      #!/usr/bin/env sh

      echo deployed at: $(TZ=Indian/Maldives date +%Y-%m-%dT%H:%M:%S%:z) > .meta
      echo branch name: $(git rev-parse --abbrev-ref HEAD) >> .meta
      echo deployed by: $USER >> .meta
      echo deployed from: $HOSTNAME >> .meta
      echo ------------------------ >> .meta
      echo "uncommited changes in the following file(s):" >> .meta
      echo ------------------------- >> .meta
      git status --porcelain=v1 >> .meta



build-sys:
      sudo nixos-rebuild switch --flake .

build-home:
      home-manager switch --flake . --dry-run 1>/dev/null
      home-manager switch --flake .


clean what:
      just clean-{{what}}


clean-all: clean-sys clean-home

clean-sys:
      sudo nix-env --delete-generations +1 --profile /nix/var/nix/profiles/system
      sudo nix store gc -vvv


fmt:
      nix fmt
clean-home:
      home-manager expire-generations -1sec
      sudo nix store gc -vvv


