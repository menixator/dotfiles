{
  pkgs,
  nur,
  lib,
  hush,
  ...
}:

let
  inherit (nur.legacyPackages.${pkgs.system}) repos;
  ids = {
    ublock = "uBlock0@raymondhill.net";
    umatrix = "uMatrix@raymondhill.net";
    dark-reader = "addon@darkreader.org";
    dearrow = "deArrow@ajay.app";
    sponsorblock = "sponsorBlocker@ajay.app";
    bitwarden = "{446900e4-71c2-419f-a6a7-df9c091e268b}";
    cookie-autodelete = "CookieAutoDelete@kennydo.com";
    res = "jid1-xUfzOsOFlzSOXg@jetpack";
    multi-account-containers = "@testpilot-containers";
  };
in

{
  programs.librewolf = {
    enable = true;
    policies = {
      DisableFormHistory = true;
      ExtensionSettings = {
        ${ids.bitwarden} = {
          default_area = "navbar";
        };
        ${ids.umatrix} = {
          default_area = "navbar";
        };
        ${ids.ublock} = {
          default_area = "navbar";
        };
      };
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
          sponsorblock
          dearrow
          old-reddit-redirect
          reddit-enhancement-suite
          stylus
          greasemonkey
          cookie-autodelete
          multi-account-containers
        ];

        force = true;

        settings.${ids.ublock}.settings = {
          hiddenSettings = {
            filterAuthorMode = true;
          };
          advancedUserEnabled = true;
          assetsBootstrapLocation = "https://gitlab.com/ironfox-oss/assets/-/raw/main/uBlock/assets.main.json";
          availableFilterLists = {
            # TODO
          };
          user-filters = hush.users.menixator.filters.ublock;

        };
        settings.${ids.res}.settings = {
          #"RESmodules.nightMode.nightModeOverrideStart" = 1757140067298;
          "RESoptions.nightMode" = {
            nightModeOn = {
              value = true;
            };
          };
        };
        settings.${ids.umatrix}.settings = {
          userMatrix = hush.users.menixator.filters.umatrix;
        };
        settings.${ids.bitwarden}.settings =
          let
            json = obj: {
              __json__ = true;
              value = lib.generators.toJSON { } obj;
            };
          in

          {

            "global_loginEmail_storedEmail" = json hush.users.menixator.email;
            "global_environment_environment" = json {
              "region" = "Self-hosted";
              "urls" = {
                "base" = "https://vault.${hush.users.menixator.domain}";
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
