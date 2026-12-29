{
  config,
  lib,
  inputs,
  pkgs,
  nixpkgs-overlays,
  ...
}: let
  cfg = config.TM.defaults;
  hwInfo = config.TM.hardware;
  inherit
    (lib)
    TM
    mkDefault
    mkMerge
    mkIf
    optional
    optionals
    ;
  inherit (config.TM) isServer;
in
  # hostInfo = lib.TM.info.allHostInfo (inputs.self);
  {
    imports = [(TM.get-shared-module "defaults")];
    # replaces nixos-hardware common cpu/pc profiles
    options.TM.defaults.hardwareTuning = {
      enable = lib.mkEnableOption "hardware tuning based on the facter report, does nothing without one" // {default = true;};
      amdPstate = lib.mkEnableOption "amd_pstate=active on Zen 3+ CPUs" // {default = true;};
    };
    config =
      mkMerge [
        (mkIf cfg.enable {
            assertions = [
              {
                assertion = ! (lib.TM.isBlacklistedKernelVersion config.boot.kernelPackages);
                message = ''
                  [Kernel Blacklisted]: Kernel version ${config.boot.kernelPackages.kernel.version} is blacklisted.
                  [Kernel Blacklisted]: Blacklisted kernels: ${lib.strings.join ", " lib.TM.blacklistedKernelVersions}
                '';
              }
            ];
            home-manager.backupFileExtension = mkDefault "home-backup";
            boot = {
              initrd.systemd = {
                suppressedUnits = lib.mkIf config.systemd.enableEmergencyMode [
                  "emergency.service"
                  "emergency.target"
                ];
              };
              loader.limine.additionalFiles = mkIf (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {"efi/memtest86/memtest86.efi" = "${pkgs.memtest86-efi}/BOOTX64.efi";};
              supportedFilesystems = [
                "ntfs"
                "btrfs"
              ];
              blacklistedKernelModules = [
                "vivid"
                # Obscure network protocols
                "ax25"
                "netrom"
                "rose"
                # Old or rare or insufficiently audited filesystems
                "adfs"
                "affs"
                "befs"
                "bfs"
                "cramfs"
                "efs"
                "erofs"
                "exofs"
                "freevxfs"
                "gfs2"
                "hfs"
                "hfsplus"
                "hpfs"
                "jffs2"
                "jfs"
                "minix"
                "nilfs2"
                "omfs"
                "qnx4"
                "qnx6"
                "sysv"
                "udf"
              ];
            };
            xdg = {
              autostart.enable = mkDefault config.TM.isGui;
              icons.enable = mkDefault config.TM.isGui;
              menus.enable = mkDefault config.TM.isGui;
              mime.enable = mkDefault config.TM.isGui;
              sounds.enable = mkDefault config.TM.isGui;
            };
            environment = {
              variables = mkIf config.TM.isServer {
                BROWSER = mkDefault "echo";
              };
              systemPackages =
                [
                  pkgs.nix-tree
                  pkgs.btop
                  pkgs.comma
                  pkgs.file
                  pkgs.gitFull
                  pkgs.htop
                  pkgs.imagemagickBig
                  pkgs.kitty.terminfo
                  pkgs.nh
                  pkgs.ripgrep
                  pkgs.rsync
                  pkgs.vim
                  pkgs.fselect
                  pkgs.jaq
                  pkgs.nix-output-monitor
                  pkgs.restic
                  pkgs.rclone
                  pkgs.unique-basenames
                  pkgs.unzip
                  pkgs.lazygit
                  pkgs.nyaa
                ]
                ++ optional config.TM.isGui pkgs.ffmpeg-full
                ++ optional (!config.TM.isGui) pkgs.ffmpeg-headless;
              etc.FLAKE_CURRENT_COMMIT = {
                text = "${config.system.configurationRevision}";
              };
              pathsToLink =
                ["/share/zsh" "/share/fish"]
                ++ optionals config.TM.isGui [
                  "/share/xdg-desktop-portal"
                  "/share/applications"
                ];
            };
            system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or "unknown";
            fonts = {
              fontDir.decompressFonts = mkDefault true;
              enableDefaultPackages = config.TM.isGui;
              fontconfig.enable = config.TM.isGui;
              packages = optional config.TM.isGui pkgs.corefonts;
            };

            programs = {
              nix-ld.libraries =
                mkIf config.programs.nix-ld.enable (
                  config.programs.steam.extraPackages
                  ++ pkgs.wine-astral.buildInputs
                  ++ pkgs.wine-astral.nativeBuildInputs
                  ++ [
                    (pkgs.runCommand "steamrun-lib" {}
                      "mkdir $out; ln -s ${config.programs.steam.package.
fhsenv}/usr/lib64 $out/lib")
                  ]
                );

              zsh = {
                enable = mkDefault true;
                autosuggestions.enable = mkDefault true;
                syntaxHighlighting.enable = mkDefault true;
              };
              nh = {
                enable = mkDefault true;
                clean = {
                  enable = mkDefault true;
                  extraArgs = mkDefault "--keep-since 30d --keep 30";
                };
              };
              starship = {
                enable = mkDefault true;
                settings = {
                  add_newline = mkDefault false;
                  battery = mkDefault {
                    full_symbol = "🔋";
                    charging_symbol = "⚡️";
                    discharging_symbol = "💀";
                    display = [
                      {
                        threshold = 10;
                        style = "bold red";
                      }
                      {
                        threshold = 30;
                        style = "bold yellow";
                      }
                    ];
                  };
                  username = {
                    show_always = mkDefault true;
                    style_user = mkDefault "bold pink";
                    style_root = mkDefault "bold red";
                  };
                  directory = {
                    substitutions = {
                      "Documents" = "󰈙 ";
                      "Downloads" = " ";
                      "Music" = " ";
                      "Pictures" = " ";
                    };
                  };
                };
              };
            };
            networking = mkMerge [
              {
                networkmanager.enable = mkDefault true;
              }
              (mkIf config.networking.networkmanager.enable {
                networkmanager = {
                  dns = mkDefault (
                    if config.services.resolved.enable
                    then "systemd-resolved"
                    else "default"
                  );
                  insertNameservers = optionals (! config.services.resolved.enable) [
                    # TailScale
                    "100.100.100.100"
                    "fd7a:115c:a1e0::53"
                    # CloudFlare
                    "1.1.1.1"
                    "1.0.0.1"
                    "2606:4700:4700::1111"
                    "2606:4700:4700::1001"
                    # Quad 9
                    "9.9.9.9"
                    "149.112.112.112"
                    "2620:fe::9"
                    "2620:fe::fe"
                  ];
                  wifi.powersave = mkDefault config.TM.isPortable;
                  settings = {
                    connection-wifi = {
                      match-device = "type:wifi";
                      "ipv4.route-metric" = 50;
                      "ipv6.route-metric" = 25;
                    };
                  };
                };
              })
            ];

            systemd = {
              enableEmergencyMode = !config.TM.isServer;
              # Servers should never suspend
              # mkIf on targets so non-servers don't get an empty suspend.target override
              targets = mkIf config.TM.isServer {suspend.enable = lib.mkForce false;};
              services.NetworkManager-wait-online.serviceConfig.ExecStart = mkDefault [
                ""
                "${lib.getExe' pkgs.networkmanager "nm-online"} -q"
              ];
            };
            services = {
              # Enable flatpak by default if the xdg portal is enabled
              # Allows running things that nix wont run easily
              flatpak.enable = mkDefault config.xdg.portal.enable;
              resolved = {
                enable = mkDefault true;
                settings.Resolve = {
                  FallbackDNS =
                    optionals config.services.tailscale.enable ["100.100.100.100" "fd7a:115c:a1e0::53"]
                    ++ [
                      "1.1.1.1"
                      "1.0.0.1"
                      "2606:4700:4700::1111"
                      "2606:4700:4700::1001"
                      "9.9.9.9"
                      "149.112.112.112"
                      "2620:fe::fe"
                      "2620:fe::9"
                    ];
                  DNSOverTLS = mkDefault "opportunistic";
                };
              };
              upower.enable = mkDefault true;
              # The keyboard with zuiyi64 board reports itself as too many features
              # This causes games to think that a controller is connected even when it isn't
              # Has to sort before 70-uaccess, or the device still gets a user ACL.
              udev.packages = [
                (pkgs.writeTextDir "lib/udev/rules.d/61-zuiyi64-not-a-joystick.rules" ''
                  SUBSYSTEM=="input", ATTRS{idVendor}=="feed", ATTRS{idProduct}=="6060", ENV{ID_INPUT_JOYSTICK}=""
                '')
              ];
              openssh = mkDefault {
                enable = true;
                settings = {
                  X11Forwarding = false;
                  KexAlgorithms = [
                    "curve25519-sha256"
                    "curve25519-sha256@libssh.org"
                    "diffie-hellman-group16-sha512"
                    "diffie-hellman-group18-sha512"
                    "sntrup761x25519-sha512@openssh.com"
                  ];
                  PasswordAuthentication = false;
                  UseDns = true;
                };
              };
              geoclue2 = {
                geoProviderUrl = mkDefault "https://api.beacondb.net/v1/geolocate";
                submissionUrl = mkDefault "https://api.beacondb.net/v2/geosubmit";
                submissionNick = mkDefault "geoclue";
              };
            };

            nixpkgs = {
              config = {
                allowUnfree = true;
                cudaSupport = config.TM.nvidia.enable;
                cudaCapabilities = ["8.6"];
              };
              overlays =
                nixpkgs-overlays
                ++ [
                  (final: prev: {
                    umu-launcher = prev.umu-launcher.override {
                      steam = config.programs.steam.package;
                    };
                    steam-run = config.programs.steam.package.run;
                    steam-run-free =
                      if config.nixpkgs.config.allowUnfree
                      then final.steam-run
                      else config.programs.steam.package.run-free;
                  })
                ];
            };
            nix = {
              daemonIOSchedClass = mkDefault (
                if isServer
                then "best-effort"
                else "idle"
              );
              settings = {
                trusted-users = [
                  "builder"
                  "root"
                  "@wheel"
                  "melody"
                ];
              };
            };
          })
        # The facter report itself is loaded in modules/nixos/helpers/facter.nix.
        # These are nixos-hardware's generic common/ profiles re-done as config
        # so they can be toggled; device-specific profiles stay per host.
        (mkIf (cfg.enable && cfg.hardwareTuning.enable && hwInfo.hasReport) (let
          inherit (config.hardware.facter) detected;
          inherit (hwInfo) cpu;
          firmware = config.hardware.enableRedistributableFirmware;
        in {
          boot = {
            # amd-pstate needs CPPC, present from Zen 3 (family 25) on
            kernelParams = mkIf (cfg.hardwareTuning.amdPstate && cpu.vendor == "AuthenticAMD" && cpu.family >= 25 && lib.versionAtLeast config.boot.kernelPackages.kernel.version "6.3") ["amd_pstate=active"];
            kernelModules = optional (cpu.kvmModule != null) cpu.kvmModule;
            # Graphics modules are left out on purpose: nvidia pulls ~200MB of GSP firmware into the initrd
            initrd.availableKernelModules = detected.boot.disk.kernelModules ++ detected.boot.keyboard.kernelModules;
          };
          services.fstrim.enable = mkIf hwInfo.nvme (mkDefault true);
          hardware.cpu = {
            amd.updateMicrocode = mkIf (hwInfo.baremetal && cpu.vendor == "AuthenticAMD") (mkDefault firmware);
            intel.updateMicrocode = mkIf (hwInfo.baremetal && cpu.vendor == "GenuineIntel") (mkDefault firmware);
          };
        }))
        (mkIf
          config.TM.knowsHiddenMove {
            sops.secrets."wifi.env" = {
              sopsFile = TM.get-secret-file "wifi.env";
              format = "dotenv";
              owner = "root";
              mode = "0400";
            };
            networking.networkmanager.ensureProfiles = {
              environmentFiles = [config.sops.secrets."wifi.env".path];
              profiles = {
                Mothers-Home = {
                  connection = {
                    id = "Mothers-Home";
                    type = "wifi";
                  };
                  ipv4 = {
                    method = "auto";
                  };
                  ipv6 = {
                    addr-gen-mode = "default";
                    method = "auto";
                  };
                  proxy = {};
                  wifi = {
                    mode = "infrastructure";
                    ssid = "$WIFI_MOM_SSID";
                  };
                  wifi-security = {
                    key-mgmt = "sae";
                    psk = "$WIFI_MOM_PSK";
                  };
                };
                Home-5G = {
                  connection = {
                    id = "Home-5G";
                    type = "wifi";
                    autoconnect-priority = "90";
                  };
                  ipv4 = {
                    method = "auto";
                  };
                  ipv6 = {
                    addr-gen-mode = "default";
                    method = "auto";
                  };
                  proxy = {};
                  wifi = {
                    mode = "infrastructure";
                    ssid = "$WIFI_HOME_B_SSID";
                  };
                  wifi-security = {
                    auth-alg = "open";
                    key-mgmt = "wpa-psk";
                    psk = "$WIFI_HOME_B_PSK";
                  };
                };
                Home-MLO = {
                  connection = {
                    autoconnect-priority = "99";
                    autoconnect =
                      if config.TM.hasWifi7
                      then "true"
                      else "false";
                    id = "Home-MLO";
                    type = "wifi";
                  };
                  ipv4 = {
                    method = "auto";
                  };
                  ipv6 = {
                    addr-gen-mode = "stable-privacy";
                    method = "auto";
                  };
                  proxy = {};
                  wifi = {
                    mode = "infrastructure";
                    ssid = "$WIFI_HOME_D_SSID";
                  };
                  wifi-security = {
                    key-mgmt = "sae";
                    psk = "$WIFI_HOME_D_PSK";
                  };
                };
                Home = {
                  connection = {
                    id = "Home";
                    type = "wifi";
                    autoconnect = "true";
                    "autoconnect-priority" = "10";
                  };
                  wifi = {
                    ssid = "$WIFI_HOME_C_SSID";
                    mode = "infrastructure";
                    hidden = "false";
                  };
                  "wifi-security" = {
                    "key-mgmt" = "wpa-psk";
                    psk = "$WIFI_HOME_C_PSK";
                  };
                  ipv4.method = "auto";
                  ipv6.method = "auto";
                };
                Hotspot_A = {
                  connection = {
                    id = "HotspotA";
                    type = "wifi";
                    autoconnect = "true";
                    "autoconnect-priority" = "30";
                  };
                  wifi = {
                    ssid = "$WIFI_HOTSPOT_A_SSID";
                    mode = "infrastructure";
                    hidden = "false";
                  };
                  "wifi-security" = {
                    "key-mgmt" = "wpa-psk";
                    psk = "$WIFI_HOTSPOT_A_PSK";
                  };
                  ipv4.method = "auto";
                  ipv6.method = "auto";
                };
                Hotspot_B = {
                  connection = {
                    id = "HotspotB";
                    type = "wifi";
                    autoconnect = "true";
                    "autoconnect-priority" = "20";
                  };
                  wifi = {
                    ssid = "$WIFI_HOTSPOT_B_SSID";
                    mode = "infrastructure";
                    hidden = "false";
                  };
                  "wifi-security" = {
                    "key-mgmt" = "wpa-psk";
                    psk = "$WIFI_HOTSPOT_B_PSK";
                  };
                  ipv4.method = "auto";
                  ipv6.method = "auto";
                };
              };
            };
          })
      ];
  }
