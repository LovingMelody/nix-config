# Melody's NixOS Flake

<a href="https://wiki.nixos.org/wiki/Flakes" target="_blank">
	<img alt="Nix Flakes Ready" src="https://img.shields.io/static/v1?logo=nixos&logoColor=d8dee9&label=Nix%20Flakes&labelColor=5e81ac&message=Ready&color=d8dee9&style=for-the-badge">
</a>

This flake is meant to unify my system configs. Code isn't designed for re-use
but please feel free to make changes to enable this

## Hosts

Every directory in `./systems` becomes a `nixosConfigurations` entry

| Host      | Desc.                                                    |
| --------- | -------------------------------------------------------- |
| Snow      | Main PC (Desktop)                                        |
| Vulpix    | Laptop (ASUS Zephyrus GA401)                             |
| Rotom     | Home server, runs the Minecraft server                   |
| Netboot   | Netboot image, meant to be served by pixiecore from Snow |
| installer | Installer ISO, `nix build .#installer-iso`               |

## Layout

| Path         | Desc.                                                            |
| ------------ | ---------------------------------------------------------------- |
| `./checks`   | Extra flake checks                                               |
| `./homes`    | Per user & host home-manager config (`user@host`)                |
| `./keys`     | SSH public keys                                                  |
| `./lib`      | Helpers, available as `lib.TM`                                   |
| `./modules`  | NixOS & home-manager modules, see [modules](./modules/README.md) |
| `./npins`    | Pinned sources that aren't flake inputs                          |
| `./overlays` | Package overrides & fixes                                        |
| `./packages` | Packages not in nixpkgs                                          |
| `./secrets`  | sops secrets, who can read what is in `.sops.yaml`               |
| `./systems`  | Hosts                                                            |
| `./topology` | Network diagram, `nix build .#topology-map`                      |

## Updates

- `sylph-co` is where changes & the scheduled updates land
- `palette-town` is the default branch, NixCI fast-forwards it to `sylph-co`
  after a green build
- Hosts with `TM.autoUpgrade` enabled upgrade from `palette-town`

## Profiling TIPS

There isnt much for profiling on nix but I have found the environment variables
`NIX_COUNT_CALLS` & `NIX_SHOW_STATS`. Set both to `1` and it outputs a large
JSON object to stderr with all the paths and whats being called frequently. Set
`NIX_SHOW_STATS_PATH` to write it to a file instead

## Nixpkgs checkout tip

```bash
mkdir nixpkgs
cd nixpkgs
git init
git remote add origin <url>
git fetch --depth 1 origin <sha1>
git checkout FETCH_HEAD
```
