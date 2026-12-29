{
  lib,
  config,
  osConfig ? {},
  pkgs,
  ...
}: let
  cfg = config.TM.gaming;

  enableMangoHud =
    config.programs.mangohud.settings
    // {
      no_display = false;
    };
  inherit
    (lib)
    mkDefault
    mkEnableOption
    mkForce
    mkIf
    mkOption
    ;
in {
  imports = [./ffxiv];
  options.TM.gaming = {
    enable =
      mkEnableOption "the gaming config for this user"
      // {
        default = (osConfig.TM.gaming.enable or false) && config.home.username != "root";
      };
    dxvk-nvapi = {
      enable = mkEnableOption "dxvk-nvapi in ~/.config/dxvk-nvapi, needs the NVIDIA driver from NixOS" // {default = false;};
      package32 = mkOption {
        type = lib.types.package;
        default = pkgs.dxvk-nvapi-w32;
        description = "32 bit dxvk-nvapi, linked to ~/.config/dxvk-nvapi/x32";
      };
      package64 = mkOption {
        type = lib.types.package;
        default = pkgs.dxvk-nvapi-w64;
        description = "64 bit dxvk-nvapi, linked to ~/.config/dxvk-nvapi/x64";
      };
      smartLink = mkEnableOption "replacing nvngx dlls in ~/Games & Steam prefixes with links to the driver's" // {default = cfg.dxvk-nvapi.enable;};
    };
    prepareWinePrefix = {
      enable = mkEnableOption "user services that prepare wine prefixes for gaming, nothing starts them automatically" // {default = true;};
      package = mkOption {
        type = lib.types.package;
        default = pkgs.wineprefix-preparer; #-git;
        description = "Package that prepares the prefixes, run with WINEPREFIX set to each path";
      };
      paths = mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = {default = "${config.home.homeDirectory}/.wine";};
        description = "Wine prefixes to prepare (name -> path), each gets an update-wine-prefix-<name> user service";
      };
    };
  };
  config = mkIf cfg.enable {
    xdg.mimeApps.defaultApplications."x-scheme-handler/ror2mm" = "r2modman.desktop";
    # catppuccin/nix replaces MangoHud.conf
    catppuccin.mangohud.enable = false;
    stylix.targets.mangohud.enable = false;
    programs.mangohud = {
      enable = true;
      enableSessionWide = mkDefault false; # Disabled since it's rendering on Gnome Shell
      settings = let
        c = name: lib.removePrefix "#" config.TM.styles.palette.${name}.hex;
        load = [(c "text") (c "peach") (c "red")];
      in
        lib.optionalAttrs config.catppuccin.enable {
          background_color = c "base";
          text_color = c "text";
          text_outline_color = c "surface0";
          gpu_color = c "green";
          gpu_load_color = load;
          cpu_color = c "blue";
          cpu_load_color = load;
          ram_color = c "pink";
          engine_color = c "red";
          fps_color = [(c "red") (c "yellow") (c "green")];
          wine_color = c "red";
          frametime_color = c "green";
        }
        // {
          alpha = mkForce 0.6;
          cpu_temp = true;
          gpu_temp = true;
          battery = osConfig.TM.isPortable or true;
          background_alpha = mkForce 0.3;
          horizontal = true;
          hud_compact = true;
          hud_no_margin = true;
          no_display = mkDefault true;
          position = "top-center";
          horizontal_stretch = false;
          frame_timing = 0;
          time = true;
          time_no_label = true;
        };
      settingsPerApplication = {
        "wine-ffxiv_dx11" = enableMangoHud;
        "wine-StarCitizen" = enableMangoHud;
        "wine-Borderlands3" = enableMangoHud;
        "wine-TheFirstDescendant" = enableMangoHud;
        "wine-M1-Win64-Shipping" = enableMangoHud;
        "wine-BlackDesert64" = enableMangoHud;
        "wine-Overwatch" = enableMangoHud;
        "wine-Warframe" = enableMangoHud;
        "wine-wwm" = enableMangoHud;
        "wine-NMS" = enableMangoHud; # No Man's Sky
        "wine-Palworld-Win64-Shipping" = enableMangoHud;
        "wine-Risk of Rain 2" = enableMangoHud;
        "wine-Cinderia" = enableMangoHud;
        "wine-Cat Quest II" = enableMangoHud;
        "wine-Fallout3" = enableMangoHud;
        "wine-FalloutNV" = enableMangoHud;
        "wine-ShadowOfMordor" = enableMangoHud;
        "wine-Wonderlands" = enableMangoHud; # Tiny Tina's Wonderlands
        "wine-RiMS" = enableMangoHud; # RiMS Racing
      };
    };
    xdg = {
      configFile = {
        "dxvk-nvapi/x32" = {
          inherit (cfg.dxvk-nvapi) enable;
          source = "${cfg.dxvk-nvapi.package32}/bin";
        };
        "dxvk-nvapi/x64" = {
          inherit (cfg.dxvk-nvapi) enable;
          source = "${cfg.dxvk-nvapi.package64}/bin";
        };
        "dxvk-nvapi/deps/nvngx.dll" = {
          inherit (cfg.dxvk-nvapi) enable;
          source = "${osConfig.hardware.nvidia.package}/lib/nvidia/wine/nvngx.dll";
        };
        "dxvk-nvapi/deps/_nvngx.dll" = {
          inherit (cfg.dxvk-nvapi) enable;
          source = "${osConfig.hardware.nvidia.package}/lib/nvidia/wine/_nvngx.dll";
        };
        "dxvk-nvapi/deps/nvngx_dlssg.dll" = {
          inherit (cfg.dxvk-nvapi) enable;
          source = "${osConfig.hardware.nvidia.package}/lib/nvidia/wine/nvngx_dlssg.dll";
        };
        "dxvk-nvapi/utils/smart-link.sh" = let
          nvngx = config.xdg.configFile."dxvk-nvapi/deps/nvngx.dll".source;
          _nvngx = config.xdg.configFile."dxvk-nvapi/deps/_nvngx.dll".source;
          nvngx_dlssg = config.xdg.configFile."dxvk-nvapi/deps/nvngx_dlssg.dll".source;

          smart-link =
            pkgs.writeShellScriptBin "smart-link.sh"
            ''
              #!/usr/bin/env bash
              link-files() {
                ${lib.getExe pkgs.findutils} ${config.home.homeDirectory}/Games ${config.home.homeDirectory}/.local/share/Steam/steamapps/compatdata -name "$1" -print0 |
                  while IFS= read -r -d "" line; do
                    rm -v "$line"
                    ln -sv "$2" "$line"
                  done
              }
              link-files 'nvngx.dll' '${nvngx}'
              link-files '_nvngx.dll' '${_nvngx}'
              link-files 'nvngx_dlssg.dll' '${nvngx_dlssg}'
            '';
        in {
          enable = cfg.dxvk-nvapi.smartLink;
          executable = true;
          source = lib.getExe smart-link;
          # Update links with driver updates
          onChange = lib.getExe smart-link;
        };
      };
      dataFile."wine-astral".source = pkgs.wine-astral;
    };

    systemd.user.services = mkIf cfg.prepareWinePrefix.enable (lib.attrsets.mapAttrs' (name: value:
        lib.attrsets.nameValuePair ("update-wine-prefix-" + name) {
          Unit = {
            Description = "Update wine prefix ${name}";
            RequiresMountsFor = [value];
          };
          Service = {
            Type = "oneshot";
            RemainsAfterExit = false;
            ExecStart = lib.getExe (pkgs.writeShellApplication {
              name = "update-wine-prefix";
              runtimeInputs = [pkgs.coreutils pkgs.procps pkgs.wine-astral cfg.prepareWinePrefix.package];
              # Don't touch a prefix while wine is using it. The wineserver's
              # /tmp/.wine-$UID/server-<dev>-<ino> dir can't be matched reliably
              # (bind mounts change st_dev), so skip while any of our wineservers run.
              text = ''
                if pgrep -u "$(id -u)" wineserver >/dev/null; then
                  echo "A wineserver is running, not updating $WINEPREFIX"
                  exit 0
                fi
                exec ${lib.getExe cfg.prepareWinePrefix.package}
              '';
            });
            Environment = ["WINEPREFIX=${value}"];
          };
        })
      cfg.prepareWinePrefix.paths);
  };
}
