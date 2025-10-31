{
  lib,
  pkgs,
  ...
}:

/*
  The browser extension data for containers (testpilot)
  "siteContainerMap@@_github.com": {
    "userContextId": "2",
    "neverAsk": true,
    "identityMacAddonUUID": "2cd69559-1ad5-4398-97aa-0049114ed237"
  }
*/
let
  json = pkgs.formats.json { };
  inherit (lib.attrsets)
    nameValuePair
    mapAttrs'
    mapAttrsToList
    listToAttrs
    ;
  inherit (lib.lists) flatten;
  inherit (builtins) toString;

  mkContainerDefinition = container: {
    macAddonUUID = container.value.macSettings.uuid;
    hiddenTabs = lib.mkDefault [ ];
  };
  mkContainerIdentityKey =
    container: "identitiesState@@_firefox-container-${toString container.value.id}";
  mkContainerTabIdentityKey = site: "siteContainerMap@@_${site.name}";

  mkContainerTabSettings =
    container: site:
    site.value
    // {
      userContextId = toString container.value.id;
      identityMacAddonUUID = container.value.macSettings.uuid;
    };

  containerDefinitions = mapAttrs' (
    containerName: config:
    let
      container = nameValuePair containerName config;
    in
    nameValuePair (mkContainerIdentityKey container) (mkContainerDefinition container)
  );

  tabSettings =
    tabs:
    let
      allTabSettings = mapAttrsToList (
        containerName: config:
        let
          container = nameValuePair containerName config;
        in

        mapAttrsToList (
          siteName: siteObject:
          let
            site = nameValuePair siteName siteObject;
          in
          nameValuePair (mkContainerTabIdentityKey site) (mkContainerTabSettings container site)

        ) (container.value.macSettings.sites or { })
      ) tabs;

    in
    listToAttrs (flatten allTabSettings)

  ;

  mkMacSettingsForProfile =
    profile: (containerDefinitions profile.value.containers) // (tabSettings profile.value.containers);

  macSettingsLists = mapAttrs' (
    containerName: config:
    let
      container = nameValuePair containerName config;
      containerId = "firefox-container-${toString container.value.id}";
    in
    nameValuePair containerId (
      builtins.map (val: val // { storeId = containerId; }) (
        (container.value.cadSettings or { }).lists or [ ]
      )
    )
  );

  mkCadSettingsForProfile = profile: (macSettingsLists profile.value.containers);

in
{

  options.programs.librewolf.profiles = lib.mkOption {
    type = lib.types.attrsOf (

      lib.types.submodule (
        { name, config, ... }:
        {
          options.containers = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule (_: {
                options.macSettings = lib.mkOption {
                  type = lib.types.submodule {
                    freeformType = json.type;
                  };
                  default = { };
                };

                options.cadSettings = lib.mkOption {
                  type = lib.types.submodule {
                    freeformType = json.type;
                  };
                  default = { };
                };
              })
            );
          };

          config = {
            extensions.settings."@testpilot-containers".settings = mkMacSettingsForProfile (
              nameValuePair name config
            );

            extensions.settings."CookieAutoDelete@kennydo.com".settings = {
              state = builtins.toJSON {
                lists = mkCadSettingsForProfile (nameValuePair name config);

                # enables cleaning
                settings.activeMode = {
                  name = "activeMode";
                  value = true;
                };

                settings.showNotificationAfterCleanup = {
                  name = "showNotificationAfterCleanup";
                  value = false;
                };

                settings.manualNotifications = {
                  name = "manualNotifications";
                  value = false;
                };

                # Enable container support
                settings.contextualIdentities = {
                  name = "contextualIdentities";
                  value = true;
                };

                # Enable Automatic Removal of Expression List when its Container is Removed.
                # https://github.com/Cookie-AutoDelete/Cookie-AutoDelete/wiki/Documentation#enable-automatic-removal-of-expression-list-when-its-container-is-removed
                settings.contextualIdentitiesAutoremove = {
                  name = "contextualIdentitiesAutoremove";
                  value = true;
                };
              };
            };
          };
        }
      )
    );
  };
}
