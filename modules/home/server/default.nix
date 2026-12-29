{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.TM.home-profiles.server;
  inherit (lib) mkEnableOption mkIf;
in {
  options.TM.home-profiles.server = {
    enable = mkEnableOption "the home-manager preset for servers";
  };

  config = mkIf cfg.enable {
    TM.programs.kitty.enable = false;
    home.packages = [pkgs.wezterm.terminfo];
  };
}
