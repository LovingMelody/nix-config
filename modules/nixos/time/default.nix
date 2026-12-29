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
    types
    ;
  inherit (lib.strings) optionalString;
in {
  options.TM.time = {
    enable = mkEnableOption "time settings & syncing the clock with ntpd-rs" // {default = true;};
    timeZone = mkOption {
      type = with types; nullOr str;
      default = optionalString config.TM.isGui "America/New_York";
      description = "Timezone, unset on hosts without a GUI by default";
      apply = str:
        if str == ""
        then null
        else str;
    };
    hwclock =
      mkEnableOption "keeping the hardware clock in UTC instead of local time"
      // {
        default = true;
      };
  };

  config = mkIf cfg.enable {
    time = {
      inherit (cfg) timeZone;
      hardwareClockInLocalTime = !cfg.hwclock;
    };
    # Only Enable if timezone is null - timezoned wont work if timezone is defined
    services = {
      timesyncd.enable = mkDefault false;
      ntpd-rs.enable = mkDefault (!config.boot.isContainer);
      geoclue2.enable = config.time.timeZone != null;
    };
  };
}
