# Home Module

## NameSpace - TM

Options are relative to `TM`, so `programs.x` is `TM.programs.x`

| Location       | Options                             | Description                                                |
| -------------- | ----------------------------------- | ---------------------------------------------------------- |
| ./1password    | `programs._1password`               | 1Password integration (optionally SSH agent & git signing) |
| ./aria2        | `programs.aria2`                    | aria2 defaults                                             |
| ./bash         | `shells.bash`                       | Bash environment defaults                                  |
| ./bat          | `programs.bat`                      | Bat & bat-extras                                           |
| ./btop         | `programs.btop`                     | BTop settings                                              |
| ./chrome       | `programs.chromium`                 | Chromium w/ extensions                                     |
| ./defaults     | `defaults`                          | Sensible defaults (shared with NixOS)                      |
| ./desktop      | `home-profiles.desktop`             | Home-manager preset for desktop environments               |
| ./fastfetch    | `programs.fastfetch`                | System info, shows the host's pokemon                      |
| ./firefox      | `programs.firefox`                  | Firefox w/ addons & theme                                  |
| ./fish         | `shells.fish`                       | Fish shell config                                          |
| ./fzf          | `programs.fzf`                      | Add fzf to the user & shells                               |
| ./gaming       | `gaming`                            | Gaming specific options (MangoHud, wine prefixes, FFXIV)   |
| ./geeqie       | `programs.geeqie`                   | Image viewer                                               |
| ./gh           | `programs.gh`                       | GH command line (Might remove this?)                       |
| ./git          | `programs.git`                      | Git configuration                                          |
| ./gnome        | `desktop.gnome`                     | Gnome config w/ extensions & styles                        |
| ./gpg          | `programs.gpg`                      | GPG configuration                                          |
| ./helix        | `programs.helix`                    | Helix editor config                                        |
| ./helpers      | `isGui`, `isLaptop`, `pokemon`, ... | Facts about the host, taken from the NixOS config (shared) |
| ./hyprland     | `desktop.hyprland`                  | Hyprland configuration                                     |
| ./impermanence | `impermanence`                      | Placeholder, the NixOS module does the work                |
| ./ion          | `programs.ion`                      | ION, another alt shell                                     |
| ./kitty        | `programs.kitty`                    | Kitty terminal config & styling                            |
| ./librewolf    | `programs.librewolf`                | Librewolf browser config (Delete this in favor of floorp?) |
| ./lsd          | `programs.lsd`                      | Next Gen LS command (sets aliases)                         |
| ./manpages     | `programs.man`                      | Most important thing, the manual                           |
| ./mpv          | `programs.mpv`                      | MPV config w/ keybinds and extras                          |
| ./neovim       | `programs.neovim`                   | Neovim configuration (shared with NixOS)                   |
| ./nix-index    | `programs.nix-index`                | Nix-index config, allows comma to work properly            |
| ./nushell      | `shells.nushell`                    | An alt shell                                               |
| ./opensnitch   | `security.opensnitch`               | UI for the application firewall                            |
| ./reshade      | `reshade`                           | Reshade setup (Generic)                                    |
| ./secrets      | -                                   | sops defaults (shared with NixOS)                          |
| ./server       | `home-profiles.server`              | Home-manager preset for servers                            |
| ./sound        | `sound`                             | EasyEffects & its presets                                  |
| ./spotify      | `programs.spotify`                  | Spotify config (styled with spicetify)                     |
| ./ssh          | `programs.ssh`                      | SSH client configuration                                   |
| ./starship     | `programs.starship`                 | Shell prompt, integrated into bash, zsh & fish             |
| ./streaming    | `streaming`                         | OBS & plugins                                              |
| ./styles       | `styles`                            | Unified styling for applications (shared with NixOS)       |
| ./syncthing    | `services.syncthing`                | File sync                                                  |
| ./thunderbird  | `programs.thunderbird`              | Mail client, set as the default for mail & calendars       |
| ./tmux         | `programs.tmux`                     | Tmux configuration                                         |
| ./waybar       | `programs.waybar`                   | Wayland bar config                                         |
| ./zsh          | `shells.zsh`                        | ZSH configuration                                          |
