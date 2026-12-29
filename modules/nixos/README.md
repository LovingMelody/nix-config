# NixOS Module

## NameSpace - TM

Options are relative to `TM`, so `programs.x` is `TM.programs.x`

| Location           | Options                              | Description                                                       |
| ------------------ | ------------------------------------ | ----------------------------------------------------------------- |
| ./1password        | `programs._1password`                | 1Password CLI & GUI                                               |
| ./ai               | `services.ai`                        | Ollama & Open WebUI                                               |
| ./airplay          | `airplay`                            | Cast to airplay speakers through pipewire                         |
| ./appimage         | `programs.appimage`                  | Run appimages directly (binfmt)                                   |
| ./auto-update      | `autoUpgrade`                        | Unattended upgrades from this repo                                |
| ./build-image      | -                                    | Settings for the installer ISO                                    |
| ./defaults         | `defaults`                           | Sensible defaults, WiFi profiles & hardware tuning                |
| ./gaming           | `gaming`                             | Steam, wine, kernel & everything else for games                   |
| ./gnome            | `desktop.gnome`                      | Gnome desktop                                                     |
| ./helpers          | `isGui`, `isLaptop`, `hardware`, ... | Facts about the host, filled from its facter report if it has one |
| ./hyprland         | `desktop.hyprland`                   | Hyprland desktop                                                  |
| ./impermanence     | `impermanence`                       | Keeps only the listed files & directories                         |
| ./jellyfin         | `services.jellyfin`                  | Jellyfin media server                                             |
| ./laptop           | -                                    | Power management (TLP) on laptops & handhelds                     |
| ./linode-server    | `server.hosts.linode`                | Settings for hosts at Linode                                      |
| ./liquidctl        | `services.liquidctl`                 | Sets up liquid coolers at boot                                    |
| ./minecraft-server | `server.services.minecraft`          | Fabric server w/ mods & restic backups                            |
| ./neovim           | `programs.neovim`                    | Neovim configuration (shared)                                     |
| ./nixbuild-net     | `nixbuild-net`                       | Remote builds on nixbuild.net                                     |
| ./nvidia           | `nvidia`                             | NVIDIA driver & an optional NVK boot entry                        |
| ./opensnitch       | `security.opensnitch`                | Application firewall                                              |
| ./package-versions | `current-system-packages`            | Lists installed packages in /etc                                  |
| ./s3ql             | `services.s3ql`                      | Shared cloud filesystem (S3QL), mounted by hand                   |
| ./secrets          | -                                    | sops defaults (shared)                                            |
| ./security         | `security`                           | Hardening, TPM & secure boot                                      |
| ./simd             | `simd`                               | CPU architecture used for builds (shared)                         |
| ./sound            | `sound`                              | Pipewire                                                          |
| ./spotify          | `programs.spotify`                   | Spotify, system wide                                              |
| ./streaming        | `streaming`                          | OBS & plugins                                                     |
| ./styles           | `styles`                             | Unified styling, stylix & catppuccin (shared)                     |
| ./tailscale        | `networking.tailscale`               | Tailscale, SSH & DNS                                              |
| ./time             | `time`                               | Timezone & ntpd-rs                                                |
| ./topology         | -                                    | Home network for the topology diagram                             |
| ./users            | `users`                              | Users & groups                                                    |
| ./vms              | `virt`                               | libvirt & podman                                                  |
| ./vr               | `vr`                                 | WiVRn or ALVR                                                     |
| ./wine             | `programs.wine`                      | Run windows executables directly (binfmt)                         |
| ./zfs              | `zfs`                                | ZFS & the newest kernel it supports                               |
| ./zram             | `zram`                               | Compressed swap in RAM                                            |
