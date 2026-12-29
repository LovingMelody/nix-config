# Nix modules:

| Name   | Path                         | Desc.                                                  |
| ------ | ---------------------------- | ------------------------------------------------------ |
| NixOS  | [./nixos](./nixos/README.md) | NixOS modules, mostly meant to simplify system configs |
| Home   | [./home](./home/README.md)   | Home modules, defaults based on system configuration   |
| Shared | ./shared                     | Modules used by both NixOS & home-manager              |

Every directory in `./nixos` & `./home` is loaded on every host, options live
under `TM`. The ones in `./shared` are imported by the module of the same name
in `./nixos` and/or `./home`

A new module needs a row in the README next to it, the `module-docs` check fails
without one.
