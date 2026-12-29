{
  lib,
  config,
  ...
}: let
  inherit (lib) mkIf mkEnableOption;
  cfg = config.TM.services.syncthing;
in {
  options.TM.services.syncthing = {
    enable = mkEnableOption "file sync with syncthing" // {default = true;};
  };
  config = mkIf cfg.enable {
    services.syncthing = {
      enable = true;
      tray.enable = config.TM.isGui;
    };
  };
}
