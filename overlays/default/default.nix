{
  self,
  lib,
  inputs,
  ...
}: let
  inherit (inputs) nix-reshade spicetify-nix;
  inherit (lib.TM.package-helper) evalPins pinsFor blacklistPatches shortRev;
in
  final: prev: let
    # Fetched at build time. Use `evalPins` only where the source is read during evaluation.
    pins = pinsFor final;
    pinnedOverlay = pkg: pin: ver:
      pkg.overrideAttrs (o: let
        v =
          if ver == null
          then o.version
          else ver;
      in {
        src = pin;
        version = pin.version or "${v}+${pin.revision}";
      });
    clangStdenv = pkg: pkg.override {stdenv = final.clangStdenv;};
    # Plain nixpkgs with CUDA off and none of our overlays, so its derivations match
    # what cache.nixos.org has built. Only realised when something below is evaluated.
    pkgsNoCuda =
      if final.config.cudaSupport or false
      then
        import final.path {
          localSystem = final.stdenv.buildPlatform;
          crossSystem = final.stdenv.hostPlatform;
          config = builtins.removeAttrs final.config ["_module"] // {cudaSupport = false;};
        }
      else prev;
    fast = import evalPins.nixpkgs-fast {
      inherit (final.stdenv.hostPlatform) system;
      config.allowUnfree = true;
    };
  in {
    # Firefox/Thunderbird only use onnxruntime for local ML features (translations etc.) and gimp
    # only gets cuda through suitesparse/opencv. With cudaSupport those chains change every hash,
    # forcing a source build.
    inherit (pkgsNoCuda) firefox-unwrapped thunderbird-unwrapped gimp3-with-plugins;

    inherit
      (fast)
      _1password-cli
      _1password-gui
      brave
      tailscale
      thunderbird-bin
      ;

    alvr =
      prev.alvr.overrideAttrs
      (o: {
        nativeBuildInputs = o.nativeBuildInputs ++ lib.optional final.config.cudaSupport final.cudaPackages.cuda_nvcc;
      });
    npins = pinnedOverlay (final.callPackage "${evalPins.npins}/npins.nix" {}) evalPins.npins null;
    inherit (inputs.nixpkgs-using.packages.${final.stdenv.hostPlatform.system}) nixpkgs-using;
    osm-gps-map = prev.osm-gps-map.overrideAttrs (o: {
      buildInputs = o.buildInputs ++ [final.gtk-doc];
      nativeBuildInputs = (o.nativeBuildInputs or []) ++ [final.autoreconfHook];
    });
    photoprism = prev.photoprism.override {
      ffmpeg = final.ffmpeg-full;
      imagemagick = final.imagemagickBig;
    };
    gargoyle =
      blacklistPatches ((clangStdenv prev.gargoyle).overrideAttrs {
        src = evalPins.gargoyle;
        version = builtins.replaceStrings ["\n"] [""] "${builtins.readFile (evalPins.gargoyle + "/VERSION")}-${shortRev evalPins.gargoyle.revision}";
      }) [
        "c47fed652273b4bf24a8443639883855bbc8a97d.patch"
        "plus-cve-2026-131873-131874.patch"
        "ftbfs_gcc14.patch"
      ];
    gallery-dl = pinnedOverlay prev.gallery-dl pins.gallery-dl-stable null;
    # Version here is the stable one + rev while the package itself reports the next dev version
    gallery-dl-unstable = (pinnedOverlay final.gallery-dl pins.gallery-dl null).overrideAttrs {dontCheckPythonMetadata = true;};
    yt-dlp = pinnedOverlay prev.yt-dlp pins.yt-dlp pins.yt-dlp.version;

    r2modman =
      if prev.r2modman.version == "3.2.21" && lib.functionArgs prev.r2modman.override ? electron
      then prev.r2modman.override {electron = final.electron_44;}
      else prev.r2modman;

    inherit
      (nix-reshade.system.packages.${final.stdenv.hostPlatform.system})
      reshade
      reshade-full
      reshade-shaders-full
      ;
    reshade-max = nix-reshade.system.packages.${final.stdenv.hostPlatform.system}.complete;
    rpcs3 = prev.rpcs3.override {enableDiscordRpc = true;};
    catppuccin-base16 = final.callPackage "${self}/packages/catppuccin-base16" {inherit pins;};
    xivlauncher-rb = final.callPackage "${self}/packages/xivlauncher-rb" {inherit pins;};
    rename-padded-numbers = final.callPackage "${self}/packages/rename-padded-numbers" {};
    slower = final.callPackage "${self}/packages/slower" {};
    catppuccin-obs = final.callPackage "${self}/packages/catppuccin-obs" {inherit pins;};
    nitch = final.callPackage "${self}/packages/nitch" {};
    nunif-iw3 = final.callPackage "${self}/packages/nunif-iw3" {inherit pins;};
    unique-basenames = final.callPackage "${self}/packages/unique-basenames" {};
    textools = final.callPackage "${self}/packages/textools" {wine = final.wine-astral;};
    # NOTE: This is pinned to the commit the model was trained against.
    rnnoise =
      (prev.rnnoise.override {
        modelUrl = "https://cdn.little-melody.net/Public/Linux/Rnn/rnnoise_data-female-02b.tar.gz";
        modelHash = "sha512-YI7zX0nKusqa9yziVmn0oQ1unW56KrCQhdIGiFaudwHairhpmUMxcCb9/l7ooUII8knkG+Kv+WprNALz+Eu7Ug==";
      }).overrideAttrs (o: {
        src = final.fetchFromGitHub {
          owner = "xiph";
          repo = "rnnoise";
          rev = "70f1d256acd4b34a572f999a05c87bf00b67730d";
          hash = "sha256-fkSy7Sqnx0yLfGLciHf8PaptzFVzFAeRrhE4R5z8hSw=";
        };
        version = shortRev "70f1d256acd4b34a572f999a05c87bf00b67730d";
        patches = [];
        env.NIX_CFLAGS_COMPILE =
          toString (o.env.NIX_CFLAGS_COMPILE or "")
          + lib.optionalString final.stdenv.hostPlatform.avx2Support " -mavx2 -mfma"
          + lib.optionalString final.stdenv.hostPlatform.avxSupport " -mavx"
          + lib.optionalString final.stdenv.hostPlatform.sse4_2Support " -msse4.2"
          + lib.optionalString final.stdenv.hostPlatform.ssse3Support " -mssse3";
      });

    obs-studio = prev.obs-studio.overrideAttrs (o: {
      buildInputs = o.buildInputs ++ [final.rnnoise final.libsysprof-capture];
    });

    linux-wallpaperengine = pinnedOverlay prev.linux-wallpaperengine pins.linux-wallpaperengine "git";
    mesa-git = let
      subprojects = "${evalPins.mesa}/subprojects";
      wrap = f:
        lib.listToAttrs (map (kv: lib.nameValuePair (builtins.head kv) (lib.last kv))
          (lib.remove null (map (builtins.match "([a-z_]+) = (.+)") (lib.splitString "\n" (builtins.readFile "${subprojects}/${f}")))));
      crates = lib.filter (w: lib.hasInfix "crates.io" (w.source_url or "")) (map wrap (lib.filter (lib.hasSuffix ".wrap") (lib.attrNames (builtins.readDir subprojects))));
    in
      (pinnedOverlay prev.mesa pins.mesa "git").overrideAttrs (o: {
        # renamed on main
        mesonFlags = map (builtins.replaceStrings ["-Damdgpu-virtio=true"] ["-Damd-options=use-llvm,virtio"]) o.mesonFlags;
        # nixpkgs only fetches the crates the release needs
        env =
          o.env
          // {
            MESON_PACKAGE_CACHE_DIR = final.linkFarm "mesa-git-crates" (map (w: {
                name = w.source_filename;
                path = final.fetchurl {
                  url = w.source_url;
                  sha256 = w.source_hash;
                };
              })
              crates);
          };
      });

    lutris = prev.lutris.override {
      steamSupport = true;
      extraPkgs = _pkgs: [
        final.winetricks
        final.gamescope
        final.goverlay
        final.gamemode
      ];
      extraLibraries = _pkgs: [final.mangohud];
    };

    gposingway = final.callPackage "${self}/packages/shaders/gposingway" {inherit pins;};

    mpv-unwrapped = prev.mpv-unwrapped.override {
      jackaudioSupport = true;
      sdl2Support = true;
      sixelSupport = true;
      vapoursynthSupport = true;
      ffmpeg = final.ffmpeg-full;
      stdenv = final.clangStdenv;
    };
    mpv-mpris = prev.mpv-mpris.override {
      ffmpeg = final.ffmpeg-full;
      stdenv = final.clangStdenv;
    };

    vivaldi = prev.vivaldi.override {
      proprietaryCodecs = true;
      inherit (final) vivaldi-ffmpeg-codecs;
    };

    spicePkgs = spicetify-nix.legacyPackages.${final.stdenv.hostPlatform.system};

    # EasyEffects on OpenSuse uses clang, mimic that
    easyeffects =
      clangStdenv
      (prev.easyeffects.overrideAttrs (o: {
        buildInputs = o.buildInputs ++ (with final; [llvmPackages.openmp serd.dev flac libportal libportal-qt6 libsysprof-capture libogg libvorbis libopus] ++ flac.buildInputs ++ libsndfile.buildInputs);
        cmakeFlags =
          (o.cmakeFlags or [])
          ++ [
            "-DCMAKE_CXX_SCAN_FOR_MODULES=OFF"
          ];
        version = let
          cmakeVer =
            builtins.match
            ''.*project\([[:space:]]*[^[:space:]]+[[:space:]]+VERSION[[:space:]]+([0-9][0-9.]+[0-9]).*''
            (builtins.readFile "${evalPins.easyeffects}/CMakeLists.txt");
          ver =
            builtins.elemAt (
              if cmakeVer != null
              then cmakeVer
              else ["git"]
            )
            0;
        in
          ver + "-${shortRev evalPins.easyeffects.revision}";
        src = evalPins.easyeffects;
      }));

    /*
    TODO: Changes to be upstreamed
    Anything below this line should potentially be upstreamed
    */
    obs-studio-plugins =
      prev.obs-studio-plugins
      // {
        obs-backgroundremoval = prev.obs-studio-plugins.obs-backgroundremoval.overrideAttrs {
          CUDA_BIN_PATH = "${final.cudaPackages.cudatoolkit}";
          CUDA_TOOLKIT_ROOT_DIR = "${final.cudaPackages.cudatoolkit}";
        };
        obs-ios-camera-source = final.callPackage "${self}/packages/obs-ios-camera-source" {inherit pins;};
      };
  }
