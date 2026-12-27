{
  flake.aspects.home.common.librewolf =
    {
      pkgs,
      lib,
      hush,
      self,
      inputs,
      ...
    }:

    let
      inherit (inputs) nur;
      inherit (nur.legacyPackages.${pkgs.stdenv.hostPlatform.system}) repos;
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
      imports = [ self.modules.homeManager.librewolf-containers ];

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
          containersForce = true;
          # https://searchfox.org/firefox-main/source/modules/libpref/init/StaticPrefList.yaml

          settings = {
            # disable ai slop theme
            "browser.theme.native-theme" = true;
            # An override for prefers-color-scheme for content documents.
            #   0: Dark
            #   1: Light
            #   2: Auto (system color scheme unless overridden by browser theme)
            "layout.css.prefers-color-scheme.content-override" = 0;

            # https://www.reddit.com/r/LibreWolf/comments/1d9d3k4/dark_mode_websites_despite_resist_fingerprinting/
            # Find more things you can granularly enable/disable here
            # https://searchfox.org/firefox-main/source/toolkit/components/resistfingerprinting/RFPTargets.inc
            "privacy.resistFingerprinting" = false;
            "privacy.fingerprintingProtection" = true;
            "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme,-JSDateTimeUTC";

            # prevent cookies from being cleared.
            "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
            # don't delete history
            "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = false;
            # clear downloads and formdata
            "privacy.clearOnShutdown_v2.downloads" = true; # [HIDDEN]
            # don't clear cache
            "privacy.clearOnShutdown_v2.cache" = false;
            "privacy.clearOnShutdown_v2.formdata" = true;

          };
          containers = {
            _personal = {
              color = "toolbar";
              icon = "fingerprint";
              id = 1;
              name = "Personal";

              macSettings = {
                uuid = "6fd87029-9671-4006-9706-d22759c3ea91";
              };

              cadSettings = {
                list = [
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "Z4gqRV-cop";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "ox1OZaA-R";
                  }
                ];
              };
            };
            github = {
              color = "orange";
              icon = "briefcase";
              name = "Github";
              id = 2;

              macSettings = {
                uuid = "21b38df8-bc8d-4dd6-96ab-2d0800c38b90";
                sites = {
                  "github.com".neverAsk = true;
                  "gist.github.com".neverAsk = true;
                };
              };

              cadSettings = {
                lists = [
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "3wTFqkm8di";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "P2LIVc_6Kl";
                  }

                  {
                    cleanAllCookies = true;
                    cleanSiteData = [ ];
                    cookieNames = [
                    ];
                    expression = "*.github.com";
                    id = "m-Nn0GwoD";
                    listType = "WHITE";
                  }
                ];

              };
            };

            discord = {
              color = "blue";
              icon = "dollar";
              name = "Discord";
              id = 3;
              macSettings = {
                uuid = "6f63adde-8f8b-4700-a727-6ae88064c098";
                sites = {
                  "discord.com".neverAsk = true;
                };
              };

              cadSettings = {
                lists = [
                  {
                    expression = "*.discord.com";
                    listType = "WHITE";
                    cleanAllCookies = true;
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "YIlj4DPV2";
                  }
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "E2HC7dfjbB";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "e4nfkWBJ_B";
                  }
                ];
              };
            };
            gmail = {
              color = "red";
              icon = "circle";
              name = "Gmail";
              id = 4;
              macSettings = {
                uuid = "a42500fb-be72-4f59-b5a2-e4d2f8b7a842";
                sites = {
                  "mail.google.com".neverAsk = true;
                };
              };
              cadSettings = {
                list = [
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "-zwe--2EK6";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "x5f0t0XDNz";
                  }
                ];
              };
            };

            youtube = {
              color = "red";
              icon = "chill";
              name = "Youtube";
              id = 5;
              macSettings = {
                uuid = "ee3866e9-45ea-42e5-911e-604564971dcd";
                sites = {
                  "youtube.com".neverAsk = true;
                };
              };

              cadSettings = {
                list = [
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "-hkoxZ05ej";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "YiU3ts_RIE";
                  }
                ];
              };
            };

            claude = {
              color = "red";
              icon = "fingerprint";
              name = "Claude";
              id = 6;
              macSettings = {
                uuid = "138fff98-5dac-4198-9d77-1d98ddc4f9b8";
                sites = {
                  "claude.ai".neverAsk = true;
                };
              };

              cadSettings = {
                list = [
                  {
                    expression = "_Default:WHITE";
                    listType = "WHITE";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "vtHAtDGNFI";
                  }
                  {
                    expression = "_Default:GREY";
                    listType = "GREY";
                    cleanSiteData = [ ];
                    cookieNames = [ ];
                    id = "oixxLNMWYj";
                  }
                ];
              };
            };

          };

          extSettings.${ids.cookie-autodelete} = {
            settings = {
              lists.default = [ ];
            };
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
            settings.${ids.multi-account-containers}.settings = {
              browserActionBadgesClicked = [
                "8.3.0"
                "8.3.4"
              ];
              # This has to be set or mozillaVpnHiddenToutsList gets reset
              mozillaVpnServers = [ ];
              # this will hide the annoying alert
              mozillaVpnHiddenToutsList = [ { name = "moz-permissions-warning-dot"; } ];

              onboarding-stage = 8;
              syncEnabled = false;
              containerTabsOpened = 1;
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
                global_vaultBrowserIntroCarousel_introCarouselDismissed = json true;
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

    };
}
