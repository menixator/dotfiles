# https://github.com/NixOS/nixpkgs/blob/2c558e5e70866700e727736623f53bf38da8afca/pkgs/applications/editors/neovim/utils.nix
{ pkgs
, lib
, buildLuarocksPackage
, callPackage
, vimUtils
, nodejs
, neovim-unwrapped
, bundlerEnv
, ruby
, python3Packages
, writeText
, wrapNeovimUnstable
, python3
, stdenv
}:
let
  /* returns everything needed for the caller to wrap its own neovim:
     - the generated content of the future init.vim
     - the arguments to wrap neovim with
     The caller is responsible for writing the init.vim and adding it to the wrapped
     arguments (["-u" writeText "init.vim" GENERATEDRC)]).
     This makes it possible to write the config anywhere: on a per-project basis
     .nvimrc or in $XDG_CONFIG_HOME/nvim/init.vim to avoid sideeffects.
     Indeed, note that wrapping with `-u init.vim` has sideeffects like .nvimrc wont be loaded
     anymore, $MYVIMRC wont be set etc
  */
  makeNeovimConfig =
    { withPython3 ? false
      # the function you would have passed to python3.withPackages
    , extraPython3Packages ? (_: [ ])
    , withNodeJs ? false
    , withRuby ? false
      # the function you would have passed to lua.withPackages
    , extraLuaPackages ? (_: [ ])

      # expects a list of plugin configuration
      # expects { plugin=far-vim; config = "let g:far#source='rg'"; optional = false; }
    , plugins ? [ ]
      # custom viml config appended after plugin-specific config
    , customRC ? ""

      # custom luarc config appended after plugin-specific config
    , luaRc ? ""

      # for forward compability, when adding new environments, haskell etc.
    , ...
    }@args:
    let
      rubyEnv = bundlerEnv {
        name = "neovim-ruby-env";
        gemdir = ./ruby_provider;
        postBuild = ''
          ln -sf ${ruby}/bin/* $out/bin
        '';
      };

      # transform all plugins into an attrset
      # { optional = bool; plugin = package; }
      pluginsNormalized =
        let
          defaultPlugin = {
            plugin = null;
            config = null;
            optional = false;
          };
        in
        map (x: defaultPlugin // (if (x ? plugin) then x else { plugin = x; }))
          (lib.unique (lib.flatten
            (map (x: if x ? requires then x.requires ++ [ x.plugin ] else [ x ])
              plugins)));

      pluginRC = lib.foldl
        (acc: p: if p.config != null then acc ++ [ p.config ] else acc) [ ]
        pluginsNormalized;

      pluginsPartitioned =
        lib.partition (x: x.optional == true) pluginsNormalized;
      requiredPlugins = vimUtils.requiredPluginsForPackage myVimPackage;
      getDeps = attrname: map (plugin: plugin.${attrname} or (_: [ ]));
      myVimPackage = {
        start = map (x: x.plugin) pluginsPartitioned.wrong;
        opt = map (x: x.plugin) pluginsPartitioned.right;
      };

      pluginPython3Packages = getDeps "python3Dependencies" requiredPlugins;
      python3Env = python3Packages.python.withPackages (ps:
        [ ps.pynvim ] ++ (extraPython3Packages ps)
        ++ (lib.concatMap (f: f ps) pluginPython3Packages));

      luaEnv = neovim-unwrapped.lua.withPackages (extraLuaPackages);

      # Mapping a boolean argument to a key that tells us whether to add or not to
      # add to nvim's 'embedded rc' this:
      #    let g:<key>_host_prog=$out/bin/nvim-<key>
      # Or this:
      #    let g:loaded_${prog}_provider=0
      # While the latter tells nvim that this provider is not available
      hostprog_check_table = {
        node = withNodeJs;
        python = false;
        python3 = withPython3;
        ruby = withRuby;
      };
      ## Here we calculate all of the arguments to the 1st call of `makeWrapper`
      # We start with the executable itself NOTE we call this variable "initial"
      # because if configure != {} we need to call makeWrapper twice, in order to
      # avoid double wrapping, see comment near finalMakeWrapperArgs
      makeWrapperArgs =
        let
          binPath = lib.makeBinPath (lib.optionals withRuby [ rubyEnv ]
            ++ lib.optionals withNodeJs [ nodejs ]);

          hostProviderViml =
            lib.mapAttrsToList genProviderSettings hostprog_check_table;

          # as expected by packdir
          packDirArgs.myNeovimPackages = myVimPackage;

          # vim accepts a limited number of commands so we join them all
          flags = [
            "--cmd"
            (lib.intersperse "|" hostProviderViml)
            "--cmd"
            "set packpath^=${vimUtils.packDir packDirArgs}"
          ];
        in
        [ "--inherit-argv0" "--add-flags" (lib.escapeShellArgs flags) ]
        ++ lib.optionals withRuby [
          "--set"
          "GEM_HOME"
          "${rubyEnv}/${rubyEnv.ruby.gemPath}"
        ] ++ lib.optionals (binPath != "") [ "--suffix" "PATH" ":" binPath ]
        ++ lib.optionals (luaEnv != null) [
          "--prefix"
          "LUA_PATH"
          ";"
          (pkgs.luaPackages.luaLib.genLuaPathAbsStr luaEnv)
          "--prefix"
          "LUA_CPATH"
          ";"
          (pkgs.luaPackages.luaLib.genLuaCPathAbsStr luaEnv)
        ];

      # transitive closure of plugin dependencies (plugin needs to be a derivation)
      transitiveClosure = plugin:
        [ plugin ] ++ (lib.unique (builtins.concatLists
          (map transitiveClosure plugin.dependencies or [ ])));

      findDependenciesRecursively = plugins:
        lib.concatMap transitiveClosure plugins;
      rtpPath = ".";

      packDir = packages:
        let
          linkVimlPlugin = plugin: packageName: dir: ''
            mkdir -p $out/pack/${packageName}/${dir}
            if test -e "$out/pack/${packageName}/${dir}/${
              lib.getName plugin
            }"; then
              printf "\nERROR - Duplicated vim plugin: ${
                lib.getName plugin
              }\n\n"
              exit 1
            fi
            ln -sf ${plugin}/${rtpPath} $out/pack/${packageName}/${dir}/${
              lib.getName plugin
            }
          '';

          packageLinks = packageName:
            { start ? [ ], opt ? [ ] }:
            let
              # `nativeImpl` expects packages to be derivations, not strings (as
              # opposed to older implementations that have to maintain backwards
              # compatibility). Therefore we don't need to deal with "knownPlugins"
              # and can simply pass `null`.
              depsOfOptionalPlugins =
                lib.subtractLists opt (findDependenciesRecursively opt);
              startWithDeps = findDependenciesRecursively start;
              allPlugins = lib.unique (startWithDeps ++ depsOfOptionalPlugins);
              python3Env = python3.withPackages (ps:
                lib.flatten (builtins.map
                  (plugin: (plugin.python3Dependencies or (_: [ ])) ps)
                  allPlugins));
            in
            [
              "mkdir -p $out/pack/${packageName}/start"
            ]
            # To avoid confusion, even dependencies of optional plugins are added
            # to `start` (except if they are explicitly listed as optional plugins).
            ++ (builtins.map (x: linkVimlPlugin x packageName "start")
              allPlugins) ++ [ "mkdir -p $out/pack/${packageName}/opt" ]
            ++ (builtins.map (x: linkVimlPlugin x packageName "opt") opt)
            # Assemble all python3 dependencies into a single `site-packages` to avoid doing recursive dependency collection
            # for each plugin.
            # This directory is only for python import search path, and will not slow down the startup time.
            ++ [
              "mkdir -p $out/pack/${packageName}/start/__python3_dependencies"
              "ln -s ${python3Env}/${python3Env.sitePackages} $out/pack/${packageName}/start/__python3_dependencies/python3"
            ];
        in
        stdenv.mkDerivation {
          name = "nvim-pack-dir";
          src = ./.;
          installPhase = lib.concatStringsSep "\n"
            (lib.flatten (lib.mapAttrsToList packageLinks packages));
          preferLocalBuild = true;
        };
      nativeImpl = packages: ''
        set packpath^=${packDir packages}
        set runtimepath^=${packDir packages}
      '';
      # https://github.com/NixOS/nixpkgs/blob/f3d0897be466aa09a37f6bf59e62c360c3f9a6cc/pkgs/applications/editors/vim/plugins/vim-utils.nix#L225-L287
      /* Generates a vimrc string

         packages is an attrset with {name: { start = [ vim derivations ]; opt = [ vim derivations ]; }
         Example:
           vimrcContent {

             packages = { home-manager = { start = [vimPlugins.vim-fugitive]; opt = [];};
             beforePlugins = '';
             customRC = ''let mapleader = " "'';

           };
      */
      vimrcContent =
        { packages ? null
        , vam ? null
        , # deprecated
          pathogen ? null
        , # deprecated
          plug ? null
        , beforePlugins ? ''
            " configuration generated by NIX
            set nocompatible
          ''
        , customRC ? null
        }:

        let
          entries = [ beforePlugins ]
            ++ lib.optional (packages != null && packages != [ ])
            (nativeImpl packages) ++ [ customRC ];

        in
        lib.concatStringsSep "\n"
          (lib.filter (x: x != null && x != "") entries);

      manifestRc = vimrcContent ({ customRC = ""; });
      # we call vimrcContent without 'packages' to avoid the init.vim generation
      neovimRcContent = vimrcContent ({
        beforePlugins = "";
        customRC = lib.concatStringsSep "\n" (pluginRC ++ [ customRC ]);
        packages = null;
      });

    in
    builtins.removeAttrs args [ "plugins" ] // {
      wrapperArgs = makeWrapperArgs;
      inherit neovimRcContent;
      inherit manifestRc;
      inherit python3Env;
      inherit luaEnv;
      inherit withNodeJs;
      packpathDirs = { myNeoVimPackages = { }; };
    } // lib.optionalAttrs withRuby { inherit rubyEnv; };

  genProviderSettings = prog: withProg:
    if withProg then
      "let g:${prog}_host_prog='${placeholder "out"}/bin/nvim-${prog}'"
    else
      "let g:loaded_${prog}_provider=0";

in
{ inherit makeNeovimConfig; }
