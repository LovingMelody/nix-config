{
  lib,
  config,
  ...
}: let
  cfg = config.TM.time;
  inherit
    (lib)
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    literalExpression
    types
    ;
  inherit (lib.strings) optionalString;
in {
  options.TM.time = {
    enable = mkEnableOption "time settings & syncing the clock with ntpd-rs" // {default = true;};
    timeZone = mkOption {
      type = with types; nullOr str;
      default = optionalString config.TM.isGui "America/New_York";
      description = "Timezone, unset on hosts without a GUI by default. With `automatic` it's only used until the first location";
      apply = str:
        if str == ""
        then null
        else str;
    };
    automatic =
      mkEnableOption "setting the timezone from the current location (geoclue)"
      // {
        default = config.TM.isPortable && config.TM.isGui;
        defaultText = literalExpression "config.TM.isPortable && config.TM.isGui";
      };
    hwclock =
      mkEnableOption "keeping the hardware clock in UTC instead of local time"
      // {
        default = true;
      };
  };

  config = mkIf cfg.enable {
    time = {
      # timedated requires a null timeZone.
      timeZone = mkIf (!cfg.automatic) cfg.timeZone;
      hardwareClockInLocalTime = !cfg.hwclock;
    };
    services = {
      timesyncd.enable = mkDefault false;
      ntpd-rs.enable = mkDefault (!config.boot.isContainer);
      automatic-timezoned.enable = cfg.automatic;
      # GNOME requires GeoClue to whitelist the bundled agent.
      geoclue2.whitelistedAgents = mkIf cfg.automatic ["gnome-shell" "io.elementary.desktop.agent-geoclue2" "geoclue-demo-agent"];
    };
    security.polkit.enable = mkIf cfg.automatic true;
    systemd = mkIf cfg.automatic {
      services.automatic-timezoned.serviceConfig = {
        Restart = mkDefault "on-failure";
        RestartSec = mkDefault 30;
      };
      # L preserves an existing timezone link.
      tmpfiles.rules = mkIf (cfg.timeZone != null) ["L /etc/localtime - - - - /etc/zoneinfo/${cfg.timeZone}"];
    };
  };
}
