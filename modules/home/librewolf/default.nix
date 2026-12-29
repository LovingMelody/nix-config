{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.TM.programs.librewolf;
  inherit (lib) mkEnableOption mkIf;
in {
  options.TM.programs.librewolf.enable =
    mkEnableOption "LibreWolf, a privacy focused fork of Firefox";

  config = mkIf cfg.enable {
    programs.librewolf = {
      enable = true;
      package = pkgs.librewolf;
    };
  };
}
