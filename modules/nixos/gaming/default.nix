{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.TM.gaming;
  inherit
    (lib)
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    types
    optional
    versions
    ;
  cachyKernelPatch = pkgs.callPackage ./cachy-kernel-patch.nix {};
  kernelSeries = versions.majorMinor config.boot.kernelPackages.kernel.version;
  cachyMatches = versions.majorMinor cachyKernelPatch.version == kernelSeries;

  # Laptop & handheld: bump the platform profile while a game runs (Performance on AC,
  # Balanced on battery) and restore whatever was active afterwards.
  # gamemode 1.8 can't drive platform_profile itself, and the custom scripts
  # run as the user, so this goes through asusd / power-profiles-daemon.
  useAsusd = config.services.asusd.enable;
  usePpd = config.services.power-profiles-daemon.enable;
  # If AC/battery changed while the game ran, the saved profile/governor are
  # stale (e.g. saved "Quiet" on battery, then restored on AC). Fall back to
  # what TLP would apply for the current power source instead.
  tlp = config.services.tlp;
  tlpSetting = name: lib.optionalString tlp.enable (toString (tlp.settings.${name} or ""));
  # TLP uses sysfs names (low-power/quiet/balanced/performance)
  toAsusctl = p:
    {
      low-power = "Quiet";
      quiet = "Quiet";
      balanced = "Balanced";
      performance = "Performance";
    }.${
      p
    } or "";
  toPpd = p:
    {
      low-power = "power-saver";
      quiet = "power-saver";
      balanced = "balanced";
      performance = "performance";
    }.${
      p
    } or "";
  toProfileName =
    if useAsusd
    then toAsusctl
    else toPpd;
  gamemodeLaptopScripts = let
    runtimeInputs =
      [pkgs.coreutils pkgs.gnused pkgs.libnotify]
      ++ optional useAsusd pkgs.asusctl
      ++ optional usePpd pkgs.power-profiles-daemon;
    common = ''
      state="''${XDG_RUNTIME_DIR:-/tmp}/gamemode-laptop-profile"
      on_ac() {
        for ps in /sys/class/power_supply/*; do
          if [ "$(cat "$ps/type" 2>/dev/null)" = Mains ] && [ "$(cat "$ps/online" 2>/dev/null)" = 1 ]; then
            return 0
          fi
        done
        return 1
      }
      if on_ac; then power=AC; else power=battery; fi
    '';
  in {
    start = pkgs.writeShellApplication {
      name = "gamemode-laptop-start";
      inherit runtimeInputs;
      text =
        common
        + (
          if useAsusd
          then ''
            current=$(asusctl profile get | sed -n 's/^Active profile: //p') || true
            if on_ac; then target=Performance; else target=Balanced; fi
            asusctl profile set "$target" || true
          ''
          else if usePpd
          then ''
            current=$(powerprofilesctl get) || true
            if on_ac; then target=performance; else target=balanced; fi
            powerprofilesctl set "$target" || true
          ''
          else ''
            current=""
            target="governor only"
          ''
        )
        + ''
          # Line 1: power source at start, line 2: profile to restore
          printf '%s\n%s\n' "$power" "$current" > "$state"
          notify-send -a GameMode -i applications-games "GameMode on" "$power — $target" || true
        '';
    };
    end = pkgs.writeShellApplication {
      name = "gamemode-laptop-end";
      inherit runtimeInputs;
      text =
        common
        + ''
          saved_power=""
          saved_profile=""
          if [ -s "$state" ]; then
            { read -r saved_power; read -r saved_profile; } < "$state" || true
            rm -f "$state"
          fi

          if [ "$saved_power" = "$power" ]; then
            profile="$saved_profile"
          else
            # Power source changed mid-game: saved values are for the other
            # source, so apply TLP's values for the current one.
            if on_ac; then
              profile=${lib.escapeShellArg (toProfileName (tlpSetting "PLATFORM_PROFILE_ON_AC"))}
              gov=${lib.escapeShellArg (tlpSetting "CPU_SCALING_GOVERNOR_ON_AC")}
            else
              profile=${lib.escapeShellArg (toProfileName (tlpSetting "PLATFORM_PROFILE_ON_BAT"))}
              gov=${lib.escapeShellArg (tlpSetting "CPU_SCALING_GOVERNOR_ON_BAT")}
            fi
            # gamemoded already restored the governor it saw at start; this
            # script runs after that, so override it (polkit allows the
            # gamemode group without auth).
            if [ -n "$gov" ]; then
              /run/wrappers/bin/pkexec ${pkgs.gamemode}/libexec/cpugovctl set "$gov" || true
            fi
          fi
        ''
        + lib.optionalString (useAsusd || usePpd) ''
          if [ -n "$profile" ]; then
            ${
            if useAsusd
            then ''asusctl profile set "$profile" || true''
            else ''powerprofilesctl set "$profile" || true''
          }
          fi
        ''
        + ''
          echo "GameMode off ($power): profile=''${profile:-unchanged}"
          notify-send -a GameMode -i applications-games "GameMode off" || true
        '';
    };
  };
in {
  options.TM.gaming = {
    enable = mkEnableOption "gaming specific configs";
    remotePlay = mkEnableOption "remote play (Sunshine & Steam)" // {default = true;};
    cachyPatches = mkEnableOption "the CachyOS kernel patches, the kernel is then built locally";
    kernel = mkOption {
      type = types.raw;
      default = pkgs.linuxPackages_latest;
      description = "Kernel package set to use, hosts with TM.zfs ignore this for the newest ZFS compatible kernel";
    };
    rsiLauncher = {
      enable =
        mkEnableOption "the RSI Launcher (Star Citizen)"
        // {
          default = true;
        };
    };
  };

  config = mkIf cfg.enable {
    fonts.packages = [pkgs.wineWow64Packages.fonts];
    environment.sessionVariables = {
      DXVK_HDR =
        if config.TM.hasHDRDisplay
        then 1
        else 0;
      DXVK_HUD = mkDefault "compiler";
    };
    programs.rsi-launcher = {
      inherit (cfg.rsiLauncher) enable;
      package = pkgs.rsi-launcher-git;
      preCommands = "export MANGOHUD=1";
      umu.enable = false;
      disableEAC = false;
      patchXwayland = false;
      enforceWaylandDrv = true;
    };
    programs = {
      moonlight-qt.enable = true;
      gamemode = {
        enable = mkDefault config.TM.isPortable;
        settings = {
          general = {
            softrealtime = mkDefault "auto";
            # >10 risks starving pipewire / the compositor under load
            renice = mkDefault 10;
            ioprio = mkDefault 0;
            inhibit_screensaver = mkDefault 1;
            desiredgov = mkDefault "performance";
            disable_splitlock = mkDefault 1;
          };
          # gamemode 1.8 pins games to a few "preferred" cores (amd-pstate
          # prefcore ranking); on a 5900HS that left games on 5/16 threads
          # and CPU-bound. Only useful on X3D / hybrid CPUs.
          cpu = {
            pin_cores = mkDefault "no";
            park_cores = mkDefault "no";
          };
          custom = mkIf config.TM.isPortable {
            start = "${gamemodeLaptopScripts.start}/bin/gamemode-laptop-start";
            end = "${gamemodeLaptopScripts.end}/bin/gamemode-laptop-end";
            script_timeout = 10;
          };
        };
      };
      gamescope = {
        enable = true;
        capSysNice = false;
      };
      steam = {
        enable = true;
        remotePlay.openFirewall = cfg.remotePlay;
        extraCompatPackages = with pkgs; [proton-ge-bin dw-proton-bin proton-cachyos-bin];
        extraPackages = with pkgs; [lsfg-vk lsfg-vk-ui umu-launcher mangohud];
        protontricks.enable = true;
        platformOptimizations.enable = true;
        extest.enable = mkDefault true;
      };
      wine = {
        ntsync = lib.versionAtLeast config.boot.kernelPackages.kernel.version "6.14";
        enable = true;
        package = mkDefault pkgs.wine-astral;
        binfmt = true;
      };
    };

    services = with pkgs; {
      xserver.modules = [xf86-input-joystick];
      udev = {
        packages = [game-devices-udev-rules];
      };
      bpftune.enable = mkDefault true;
      # GPU monitoring / fan & power control (AMD and NVIDIA)
      lact.enable = mkDefault (config.TM.nvidia.enable || config.TM.hardware.gpu.amd);
      ananicy = {
        enable = mkDefault (! config.programs.gamemode.enable);
        package = pkgs.ananicy-cpp;

        rulesProvider = pkgs.ananicy-rules-cachyos;
      };
      sunshine = {
        enable = cfg.remotePlay;
        capSysAdmin = mkDefault true;
      };
    };
    nix.settings = let
      substituters = [
        "https://nix-gaming.cachix.org"
        "https://nix-citizen.cachix.org"
      ];
      trusted-public-keys = [
        "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4="
        "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo="
      ];
    in {
      inherit substituters trusted-public-keys;
      trusted-substituters = substituters;
      extra-trusted-public-keys = trusted-public-keys;
    };

    security.pam.loginLimits = [
      {
        domain = "*";
        type = "soft";
        item = "memlock";
        value = "unlimited";
      }
      {
        domain = "*";
        type = "hard";
        item = "memlock";
        value = "unlimited";
      }
    ];
    environment = {
      etc."vulkan/implicit_layer.d/VkLayer_LS_frame_generation.json".source = "${pkgs.lsfg-vk}/share/vulkan/implicit_layer.d/VkLayer_LS_frame_generation.json";
      systemPackages =
        [
          (pkgs.makeAutostartItem {
            name = "steam";
            inherit (config.programs.steam) package;
          })
          config.programs.steam.package
        ]
        ++ (with pkgs; [
          bs-manager
          r2modman
          lsfg-vk
          lsfg-vk-ui

          lug-helper
          mangohud
          gargoyle
          mumble
          umu-launcher
          faugus-launcher
          heroic
          protonplus
          low-latency-layer
          (prismlauncher.override (o: {
            additionalLibs =
              (o.additionalLibs or [])
              ++ lib.optionals config.TM.vr.enable [
                openxr-loader
                xrizer
              ];
          }))
        ]);
    };

    warnings =
      optional (cfg.cachyPatches && !cachyMatches)
      "TM.gaming.cachyPatches: pinned for ${cachyKernelPatch.version}, building kernel ${kernelSeries} without them";

    boot = {
      kernelPackages = cfg.kernel;
      kernelPatches =
        optional (cfg.cachyPatches && cachyMatches)
        {
          name = "cachyos";
          patch = cachyKernelPatch;
          # In-tree copy clashes with the v4l2loopback module package
          structuredExtraConfig.V4L2_LOOPBACK = lib.kernel.no;
        };
      # Avoid excessive swapping with defer+madvise (CachyOS-Settings#344).
      kernel.sysfs.kernel.mm.transparent_hugepage.defrag = mkIf (cfg.cachyPatches && cachyMatches) "madvise";
    };

    hardware = {
      graphics = {
        enable = true;
        enable32Bit = true;
      };
      steam-hardware.enable = true; # Provides udev rules for controller, HTC vive, and Valve Index
    };

    TM.sound.enable = true;
  };
}
