{
  pkgs,
  nur,
  lib,
  config,
  ...
}:

let
  inherit (nur.legacyPackages.${pkgs.system}) repos;
in

{
  programs.librewolf = {
    enable = true;
    policies = {
      DisableFormHistory = true;
    };
    profiles.menixator = {
      # https://searchfox.org/firefox-main/source/modules/libpref/init/StaticPrefList.yaml
      settings = {
        "browser.theme.native-theme" = false;
        # An override for prefers-color-scheme for content documents.
        #   0: Dark
        #   1: Light
        #   2: Auto (system color scheme unless overridden by browser theme)
        "layout.css.prefers-color-scheme.content-override" = 0;

        # https://www.reddit.com/r/LibreWolf/comments/1d9d3k4/dark_mode_websites_despite_resist_fingerprinting/
        "privacy.resistFingerprinting" = false;
        "privacy.fingerprintingProtection" = true;
        "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";
      };
      extensions = {
        packages = with repos.rycee.firefox-addons; [
          ublock-origin
          umatrix
          darkreader
          bitwarden
        ];

        force = true;

        settings."uBlock0@raymondhill.net".settings = {
          hiddenSettings = {
            filterAuthorMode = true;
          };
          advancedUserEnabled = true;
          assetsBootstrapLocation = "https://gitlab.com/ironfox-oss/assets/-/raw/main/uBlock/assets.main.json";
          availableFilterLists = {
            # TODO
          };
          user-filters = ''
            ! 22 Dec 2024 https://app.chitchat.gg
            app.chitchat.gg##.text-background.dark\:text-foreground.select-text.sm\:flex.pt-6.justify-end.flex-col.hidden.relative
            app.chitchat.gg##.text-sm.text-center.p-2.bg-warning.justify-center.items-center.flex-row.w-full.h-8.flex
            app.chitchat.gg##.max-w-lg.pb-2.px-4.h-full.mt-4 > .py-2

            ! 23 Dec 2024 https://www.twitch.tv
            www.twitch.tv##.ceAbGI.Layout-sc-1xcs6mc-0

            ! Hide Includes Paid Promotion link in youtube thumbnails
            www.youtube.com##.ytmPaidContentOverlayLink

            ! 11 Jan 2025 https://www.whois.com
            www.whois.com##aside

            ! 31 Jan 2025 https://mangadex.org
            mangadex.org##.chapter > a img[src^=/img]:not([src$="gb.svg"]):upward(3)

            ! 14 Feb 2025 https://docs.crowdsec.net
            ||docs.crowdsec.net/img/console_ad_light_alt.svg$image
            ||docs.crowdsec.net/img/console_ad_light_alt.svg$image
            ||docs.crowdsec.net/img/console_ad_dark.svg$image

            ! 31 Mar 2025 https://comick.io
            comick.io###comment-section

            ! 1 Apr 2025 https://comick.io
            comick.io##.blur:remove-class(blur)
            ||comick.io/sw.js$script,1p

            ! 16 Apr 2025 https://animekai.to
            animekai.to###cm-widget

            ! 15 Aug 2025 https://thisweekinvideogames.com
            thisweekinvideogames.com##.paywall-modal
          '';

        };
        settings."{446900e4-71c2-419f-a6a7-df9c091e268b}".settings =
          let
            json = obj: {
              __json__ = true;
              value = lib.generators.toJSON { } obj;
            };
          in

          {
            "global_loginEmail_storedEmail" = json config.hush.primaryEmail;

            "global_environment_environment" = json {
              "region" = "Self-hosted";
              "urls" = {
                "base" = "https://vault.${config.hush.primarySLD}";
                "api" = null;
                "identity" = null;
                "webVault" = null;
                "icons" = null;
                "notifications" = null;
                "events" = null;
                "keyConnector" = null;
              };
            };
          };

      };

    };
  };

}
