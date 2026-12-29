{
  lib,
  config,
  ...
} @ args: let
  inherit (lib) mkEnableOption mkOption types;
  # Basic redef to inherit OS config
  # There is a better way to do this but I dont know it
  # Should probably get added to lib.TM eventually...
  fromOS = import ./fromOS.nix {inherit lib args;};
  mkEnableTarget = txt: module: (mkEnableOption txt) // {default = fromOS module false;};
  mkDisableTarget = txt: module: (mkEnableOption txt) // {default = fromOS module true;};
in {
  options.TM = {
    isDesktop = mkEnableTarget "desktop defaults. Exactly one of isDesktop, isLaptop & isHandheld must be set, servers included" ["isDesktop"];
    isGui = mkEnableTarget "defaults for a graphical environment" ["isGui"];
    isHandheld = mkEnableTarget "gaming handheld defaults (TLP, WiFi powersave & gamemode)" ["isHandheld"];
    isLaptop = mkEnableTarget "laptop defaults (TLP, WiFi powersave, gamemode & PRIME offload)" ["isLaptop"];
    isPortable = mkOption {
      description = "If the host is a laptop or a handheld, set from isLaptop & isHandheld";
      type = types.bool;
      readOnly = true;
      default = config.TM.isLaptop || config.TM.isHandheld;
    };
    isServer = mkEnableTarget "server defaults (never suspends, no emergency mode or direnv)" ["isServer"];
    isWSL = mkEnableTarget "defaults for WSL, nothing reads this yet" ["isWSL"];
    hasHDRDisplay = mkEnableTarget "HDR, for hosts with a HDR capable display" ["hasHDRDisplay"];
    hasWifi7 = mkEnableTarget "connecting to the WiFi 7 (MLO) network, for hosts that support it" ["hasWifi7"];

    imageFormat = mkOption {
      # null = normal system build; image builds set e.g. "iso", "sd-aarch64".
      type = types.nullOr types.str;
      default = fromOS ["imageFormat"] null;
      description = "Image format being built, if any. Replaces the old `format` module arg, nothing reads this yet";
    };
    knowsHiddenMove = mkEnableTarget "the shared secrets (binary cache, WiFi, font & Tailscale key). The host's key has to be in .sops.yaml" ["knowsHiddenMove"];
    libExtra = mkOption {
      description = "Helpers that need the config, the rest is in lib.TM";
      type = types.attrs;
      default = fromOS ["libExtra"] {
        inherit mkDisableTarget mkEnableTarget fromOS;
      };
    };
    defaultNetworkAdapter = mkOption {
      description = "Default Network interface for system";
      type = types.nullOr types.str;
      default = fromOS ["defaultNetworkAdapter"] null;
    };
    pokemon = {
      name = mkOption {
        description = "Pokemon of the host, shown by fastfetch";
        type = types.nullOr types.str;
        default =
          fromOS [
            "pokemon"
            "name"
          ]
          null;
      };
      pokedex = mkOption {
        description = "Pokedex number of the host's pokemon";
        type = types.nullOr types.int;
        default =
          fromOS [
            "pokemon"
            "pokedex"
          ]
          null;
      };
      variant = mkOption {
        description = "Variant of the pokemon (EX: Alolan)";
        type = types.nullOr types.str;
        default =
          fromOS [
            "pokemon"
            "variant"
          ]
          null;
      };
      shiny = mkEnableTarget "the shiny version of the pokemon" [
        "pokemon"
        "shiny"
      ];
    };
  };
  config = {
    warnings = lib.optional (
      config.TM.defaultNetworkAdapter == null
    ) "TM.defaultNetworkAdapter is not defined";
    TM.libExtra = {
      inherit mkDisableTarget mkEnableTarget fromOS;
    };
    assertions = [
      {
        assertion = lib.count lib.id [config.TM.isDesktop config.TM.isLaptop config.TM.isHandheld] == 1;
        message = "Exactly one of `config.TM.isDesktop` / `config.TM.isLaptop` / `config.TM.isHandheld` must be set";
      }
    ];
  };
}
