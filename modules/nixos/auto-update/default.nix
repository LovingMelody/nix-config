# Enables system upgrades using system.autoUpgrade
{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.TM.autoUpgrade;
  inherit
    (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
in {
  options.TM.autoUpgrade = {
    enable = mkEnableOption "automatic upgrades from the default branch of this repo" // {default = true;};
    operation = mkOption {
      type = types.enum [
        "switch"
        "boot"
      ];
      default = "switch";
      description = "Whether an upgrade applies right away (switch) or on the next boot (boot)";
    };
    dates = mkOption {
      type = types.str;
      default = "daily";
      description = "When to upgrade, format is {manpage}`systemd.time(7)`";
    };
    allowReboot = mkEnableOption "rebooting for kernel, module or initrd updates";
    randomizedDelaySec = mkOption {
      type = types.str;
      default = "1h";
      description = "Random delay added to each upgrade, format is {manpage}`systemd.time(7)`";
    };
    persistent = mkEnableOption "catching up on an upgrade missed while powered off" // {default = true;};
    flags = mkOption {
      type = types.listOf types.str;
      default =
        ["-L" "--verbose" "--verbose"]
        ++ lib.optionals (builtins.hasAttr "specialisation" config.environment.etc) ["--specialisation" config.environment.etc.specialisation.text];
      description = "Flags for nixos-rebuild, setting this replaces the defaults (logging & staying on the current specialisation)";
    };
  };

  config = mkIf cfg.enable {
    # Git is needed for the flake to be able to update itself
    environment.systemPackages = [pkgs.git];
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    system.autoUpgrade = {
      inherit
        (cfg)
        enable
        operation
        dates
        allowReboot
        randomizedDelaySec
        persistent
        flags
        ;
      flake = lib.TM.info.url;
    };
  };
}
