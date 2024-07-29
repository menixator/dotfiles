{pkgs, ...}: {
  # Fixes an issue with jmp where using
  # https://github.com/jellyfin/jellyfin-media-player/issues/405#issuecomment-1606572053
  nixpkgs.overlays = [
    (final: prev: {
      jellyfin-media-player = prev.jellyfin-media-player.overrideAttrs (finalAttrs: prevAttrs: {
        patches =
          (prevAttrs.patches or [])
          ++ [
            (
              final.pkgs.writeText
              "jellyfin-media-player-skip-intro.patch"
              /*
              diff
              */
              ''
                --- a/native/skipIntroPlugin.js	1970-01-01 05:00:01.000000000 +0500
                +++ b/native/skipIntroPlugin.js	2024-01-16 10:34:09.215694918 +0500
                @@ -84,6 +84,13 @@
                                 });
                             }

                +            function handleClick(e) {
                +                e.preventDefault();
                +                e.stopPropagation();
                +                skipIntro();
                +                document.querySelector('.skipIntro .btnSkipIntro').removeEventListener('click', handleClick, { useCapture: true });
                +            }
                +
                             async function injectSkipIntroHtml() {
                                 const playerContainer = await waitForElement('.upNextContainer', 5000);
                                 // inject only if it doesn't exist
                @@ -91,11 +98,7 @@
                                     playerContainer.insertAdjacentHTML('afterend', skipIntroHtml);
                                 }

                -                document.querySelector('.skipIntro .btnSkipIntro').addEventListener('click', (e) => {
                -                    e.preventDefault();
                -                    e.stopPropagation();
                -                    skipIntro();
                -                }, { useCapture: true });
                +                document.querySelector('.skipIntro .btnSkipIntro').addEventListener('click', handleClick, { useCapture: true });

                                 if (window.PointerEvent) {
                                     document.querySelector('.skipIntro .btnSkipIntro').addEventListener('pointerdown', (e) => {
              ''
            )
          ];
      });
    })
  ];
}
