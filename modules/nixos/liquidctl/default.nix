{
  lib,
  pkgs,
  config,
  ...
}: let
  cfg = config.TM.services.liquidctl;
  inherit
    (lib)
    concatStringsSep
    getExe
    mapAttrsToList
    mkEnableOption
    mkIf
    mkOption
    types
    ;
in {
  options.TM.services.liquidctl = {
    enable = mkEnableOption "setting up liquid coolers with liquidctl at boot";
    config = mkOption {
      # { device-name = { commands = [ "command" ]; };
      type = types.attrsOf (types.attrsOf (types.listOf types.str));
      default = {};
      description = ''
        Commands to run for each device, the name is what liquidctl matches with -m.
        Every device is initialized before the commands run.
      '';
      example = ''
        {
          kraken = {
            commands = [
              "set pump speed 100"
              "set fan speed 100"
              "set lcd screen liquid"
            ];
          };
        }
      '';
    };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [pkgs.liquidctl];
    services.udev.packages = [pkgs.liquidctl];
    systemd.services.liquidctl = {
      wantedBy = ["multi-user.target"];
      # Udev rules are needed
      wants = ["systemd-udev-settle.service"];
      after = ["systemd-udev-settle.service"];
      # Only run once
      serviceConfig = {
        Type = "oneshot";
        PrivateNetwork = true;
        ProtectHostname = true;
        LockPersonality = true;
        ProtectClock = true;
        ProtectHome = true;
        CapabilityBoundingSet = "";
        NoNewPrivileges = true;
      };
      # Run commands defined in configuration
      # EX: { kraken = { commands = [ "set pump speed 100" "set fan speed 100" "set lcd screen liquid" ]; }; }
      # Result:
      #  liquidctl initialize -m kraken
      #
      #  liquidctl -m kraken set pump speed 100
      #  liquidctl -m kraken set fan speed 100
      #  liquidctl -m kraken set lcd screen liquid
      script = ''
        ${concatStringsSep "\n" (
          mapAttrsToList (device: _attrs: ''
            ${getExe pkgs.liquidctl} initialize -m '${device}'
          '')
          cfg.config
        )}

        ${concatStringsSep "\n" (
          mapAttrsToList (device: attrs: ''
            ${concatStringsSep "\n" (
              map (command: "${getExe pkgs.liquidctl} -m '${device}' ${command}") attrs.commands
            )}
          '')
          cfg.config
        )}
      '';
    };
  };
}
