{
  description = "Melody's NixOS configuration";

  outputs = {
    self,
    systems,
    ...
  } @ inputs: let
    lib = inputs.nixpkgs.lib.extend (_final: _prev:
      {
        ${self.namespace} = import ./lib {
          inherit self;
          inherit (inputs.nixpkgs) lib;
        };
      }
      // inputs.home-manager.lib);
    nixpkgs-overlays = [
      inputs.niri.overlays.default
      inputs.nix-citizen.overlays.default
      inputs.nix-citizen.overlays.steamcompattools
      inputs.self.overlays.default
      inputs.nix-minecraft.overlays.default
      inputs.nix-output-monitor.overlays.default
      inputs.nix-topology.overlays.default
      inputs.rust-overlay.overlays.default
    ];
    listdir = dir: builtins.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir dir));
    defineModules = type:
      builtins.listToAttrs (map (name: {
        inherit name;
        # Paths preserve module locations in diagnostics.
        value = "${self}/modules/${type}/${name}";
      }) (listdir "${self}/modules/${type}"));
    defineNixpkgs = system:
      import inputs.nixpkgs {
        inherit system;
        overlays = nixpkgs-overlays;
        config = {allowUnfree = true;};
      };
    forAllSystems = f: lib.genAttrs (builtins.filter (sys: sys != "x86_64-darwin") (import systems)) (system: f (defineNixpkgs system));
    treefmtEval = forAllSystems (pkgs: inputs.treefmt-nix.lib.evalModule pkgs ./treefmt.nix);
  in {
    inherit lib;
    namespace = "TM";
    revision = self.rev or self.dirtyRev or "unknown";
    nixosModules = defineModules "nixos";
    homeModules = defineModules "home";
    formatter = builtins.mapAttrs (_n: v: v.config.build.wrapper) treefmtEval;
    checks =
      (builtins.mapAttrs (_n: v: v.config.build.check self) treefmtEval)
      // {
        x86_64-linux = {
          module-docs = (defineNixpkgs "x86_64-linux").callPackage ./checks/module-docs.nix {};
          Rotom = self.nixosConfigurations.Rotom.config.system.build.toplevel;
          Snow = self.nixosConfigurations.Snow.config.system.build.toplevel;
          Vulpix = self.nixosConfigurations.Vulpix.config.system.build.toplevel;
        };
      };
    overlays.default = import ./overlays/default {inherit inputs self lib;};
    androidImages = {
      dumpling = inputs.robotnix.lib.robotnixSystem {
        flavor = "lineageos";
        device = "dumpling";
        apps = {
          fdroid.enable = true;
          seedvault.enable = true;
        };
        nixpkgs.overlays = nixpkgs-overlays;
      };
    };
    nixosConfigurations = let
      inherit (inputs.nixpkgs.lib) nixosSystem filterAttrs;
      mkHost = host:
        nixosSystem rec {
          system = import "${self}/systems/${host}/system.nix";
          specialArgs = {
            inherit system host lib self nixpkgs-overlays;
            inputs = inputs // {inherit self;};
          };
          modules =
            [
              "${self}/systems/${host}"
              ({config, ...}: {
                system.stateVersion = lib.TM.stateVersion.nixos;
                networking.hostName = host;
                home-manager = {
                  useGlobalPkgs = true;
                  useUserPackages = true;
                  extraSpecialArgs = specialArgs // {osConfig = config;};
                  sharedModules =
                    [
                      inputs.catppuccin.homeModules.catppuccin
                      inputs.nix-index-database.homeModules.nix-index
                      inputs.nvf.homeModules.default
                      inputs.sops-nix.homeManagerModules.sops
                      inputs.stylix.homeModules.stylix
                      inputs.nixcord.homeModules.default
                    ]
                    ++ (lib.mapAttrsToList (_: m: m) self.homeModules);
                };
              })
              inputs.disko.nixosModules.disko
              inputs.home-manager.nixosModules.home-manager
              inputs.lix.nixosModules.default
              inputs.nix-gaming.nixosModules.pipewireLowLatency
              inputs.nix-gaming.nixosModules.platformOptimizations
              inputs.nix-gaming.nixosModules.wine
              inputs.nix-citizen.nixosModules.StarCitizen
              inputs.nix-minecraft.nixosModules.minecraft-servers
              inputs.nvf.nixosModules.default
              inputs.sops-nix.nixosModules.sops
              inputs.spicetify-nix.nixosModules.default
              inputs.stylix.nixosModules.stylix
              inputs.catppuccin.nixosModules.catppuccin
              inputs.lanzaboote.nixosModules.lanzaboote
              inputs.impermanence.nixosModules.impermanence
              inputs.nix-topology.nixosModules.default
              inputs.nixpkgs-xr.nixosModules.nixpkgs-xr
            ]
            ++ (lib.mapAttrsToList (_: m: m) self.nixosModules);
        };
    in
      builtins.mapAttrs (name: _: mkHost name) (filterAttrs (_n: t: t == "directory") (builtins.readDir "${self}/systems"));
    packages = forAllSystems (pkgs:
      {
        inherit
          (pkgs)
          star-citizen
          rsi-launcher
          wine-astral
          catppuccin-base16
          gargoyle
          gallery-dl
          gallery-dl-unstable
          nitch
          rename-padded-numbers
          textools
          unique-basenames
          gposingway
          slower
          brave
          discord
          nixpkgs-using
          r2modman
          ;
        # nunif-iw3 needs older CUDA libraries (44679cd).
        inherit (pkgs.kdePackages) qtwebengine;
        inherit (pkgs.obs-studio-plugins) obs-ios-camera-source obs-image-reaction;
        topology-map =
          (import inputs.nix-topology {
            inherit pkgs;
            modules = [
              ./topology
              # Skip the boot images
              {nixosConfigurations = removeAttrs self.nixosConfigurations ["Netboot" "installer"];}
            ];
          }).config.output;

        installer-iso = self.nixosConfigurations.installer.config.system.build.images.iso-installer;

        _nix-ci-promote-task = pkgs.callPackage ./packages/_nix-ci-promote-task {};
      }
      # Heavy builds as their own ci jobs, so Snow & Vulpix don't both build them
      # These build against Snow for now since Snow & Vulpix follow the same
      # Package set
      // lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") (let
        inherit (self.nixosConfigurations.Snow) config;
        hostPkgs = self.nixosConfigurations.Snow.pkgs;
      in {
        _nix-ci-anki = hostPkgs.anki;
        _nix-ci-bluedevil = hostPkgs.kdePackages.bluedevil;
        _nix-ci-breeze = hostPkgs.kdePackages.breeze; # brings most of KDE Frameworks 5
        _nix-ci-bs-manager = hostPkgs.bs-manager;
        _nix-ci-cudnn-frontend = hostPkgs.cudaPackages.cudnn-frontend;
        _nix-ci-discord-phoenix = config.home-manager.users.melody.programs.nixcord.finalPackage.phoenix; # brings sunbird
        _nix-ci-easyeffects = hostPkgs.easyeffects;
        _nix-ci-ffmpeg-full = hostPkgs.ffmpeg-full;
        _nix-ci-firefox = hostPkgs.firefox-unwrapped; # normally from cache.nixos.org, 2h if it ever is not
        _nix-ci-gimp = hostPkgs.gimp3-with-plugins; # the gmic plugin uses Qt 5
        _nix-ci-haruna = hostPkgs.haruna;
        _nix-ci-kdeplasma-addons = hostPkgs.kdePackages.kdeplasma-addons;
        _nix-ci-kio-extras-kf5 = hostPkgs.kdePackages.kio-extras-kf5;
        _nix-ci-llama-cpp = hostPkgs.llama-cpp;
        _nix-ci-lsfg-vk = hostPkgs.lsfg-vk;
        _nix-ci-lsfg-vk-ui = hostPkgs.lsfg-vk-ui;
        _nix-ci-mumble = hostPkgs.mumble;
        _nix-ci-nvidia-x11 = config.hardware.nvidia.package;
        _nix-ci-obs-backgroundremoval = hostPkgs.obs-studio-plugins.obs-backgroundremoval;
        _nix-ci-obs-studio = hostPkgs.obs-studio;
        _nix-ci-ollama = hostPkgs.ollama;
        _nix-ci-onnxruntime = hostPkgs.onnxruntime;
        _nix-ci-opencv = hostPkgs.opencv;
        _nix-ci-openvino = hostPkgs.openvino;
        _nix-ci-plasma-desktop = hostPkgs.kdePackages.plasma-desktop;
        _nix-ci-plasma-login-manager = hostPkgs.kdePackages.plasma-login-manager;
        _nix-ci-plasma-workspace = hostPkgs.kdePackages.plasma-workspace; # brings kwin, the other Plasma jobs wait for it
        _nix-ci-pyqt5 = hostPkgs.python3Packages.pyqt5; # for the anki review-heatmap addon
        # Every job that uses Qt 5 waits for these three, or each job would build its own.
        # TM.simd changes qtbase's configure flags, so Qt 5 is never in cache.nixos.org
        _nix-ci-qt5-qtdeclarative = hostPkgs.libsForQt5.qtdeclarative; # brings qtbase
        _nix-ci-qt5-qttools = hostPkgs.libsForQt5.qttools;
        _nix-ci-qt5-qtwayland = hostPkgs.libsForQt5.qtwayland;
        _nix-ci-spotify = hostPkgs.spotify;
        _nix-ci-suitesparse = hostPkgs.suitesparse;
        _nix-ci-sunshine = hostPkgs.sunshine;
        _nix-ci-vivaldi = hostPkgs.vivaldi;
        _nix-ci-vscode = hostPkgs.vscode;
        _nix-ci-wayvr = hostPkgs.wayvr;
        _nix-ci-wivrn = hostPkgs.wivrn;
        _nix-ci-xdg-desktop-portal-kde = hostPkgs.kdePackages.xdg-desktop-portal-kde;
      }));
  };
  nixConfig = {
    extra-substituters = [];
    extra-trusted-public-keys = [];
  };
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    androidPkgs = {
      url = "github:tadfisher/android-nixpkgs";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        devshell.follows = "devshell";
        flake-utils.follows = "flake-utils";
      };
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };
    };
    devshell = {
      url = "github:numtide/devshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-compat = {
      url = "https://git.lix.systems/lix-project/flake-compat/archive/main.tar.gz";
      flake = false;
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs.systems.follows = "systems";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs = {
        home-manager.follows = "home-manager";
        nixpkgs.follows = "nixpkgs";
      };
    };
    ini-merger = {
      url = "github:LovingMelody/ini-merger";
      inputs = {
        flake-parts.follows = "flake-parts";
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        rust-overlay.follows = "rust-overlay";
        pre-commit.follows = "";
      };
    };
    lix = {
      url = "https://git.lix.systems/lix-project/lix/archive/main.tar.gz";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };

    niri = {
      url = "github:YaLTeR/niri";
      inputs = {
        nixpkgs.follows = "nixpkgs";
      };
    };
    nix-citizen = {
      url = "github:LovingMelody/nix-citizen";
      inputs = {
        nix-gaming.follows = "nix-gaming";
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
        flake-compat.follows = "flake-compat";
      };
    };
    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs = {
        flake-parts.follows = "flake-parts";
        nixpkgs.follows = "nixpkgs";
      };
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nix-index/nixpkgs";
    };
    nix-index = {
      url = "github:nix-community/nix-index";
      inputs = {
        flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
      };
    };
    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs = {
        flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };
    nix-output-monitor = {
      url = "github:maralorn/nix-output-monitor";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
        git-hooks.follows = "nix-gaming/git-hooks";
      };
    };
    nix-reshade = {
      url = "github:LovingMelody/nix-reshade";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
    nix-topology = {
      url = "github:oddlama/nix-topology";
      inputs = {
        flake-parts.follows = "flake-parts";
        nixpkgs.follows = "nixpkgs";
      };
    };
    nixcord = {
      url = "github:4evy/nixcord";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      inputs = {
        disko.follows = "disko";
        nixpkgs.follows = "nixpkgs";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-using = {
      url = "github:uncenter/nixpkgs-using";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-xr = {
      url = "github:nix-community/nixpkgs-xr";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        treefmt-nix.follows = "treefmt-nix";
        flake-utils.follows = "flake-utils";
        flake-compat.follows = "flake-compat";
      };
    };
    nvf = {
      url = "github:NotAShelf/nvf";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-compat.follows = "flake-compat";
      };
    };
    robotnix = {
      url = "github:nix-community/robotnix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        androidPkgs.follows = "androidPkgs";
        flake-compat.follows = "flake-compat";
        treefmt-nix.follows = "treefmt-nix";
      };
    };
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
        tinted-schemes.follows = "schemes";
        flake-parts.follows = "flake-parts";
      };
    };
    systems.url = "github:nix-systems/default";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
