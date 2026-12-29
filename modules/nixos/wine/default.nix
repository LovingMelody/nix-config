{
  pkgs,
  config,
  lib,
  ...
}: let
  cfg = config.TM.programs.wine;
  inherit
    (lib)
    mkIf
    mkEnableOption
    mkOption
    ;
in {
  options.TM.programs.wine = {
    binfmt = mkEnableOption "running windows executables directly with wine (binfmt)";
    package = mkOption {
      description = "Wine package to use";
      default = pkgs.wine-astral;
    };
  };

  config = mkIf cfg.binfmt {
    environment.systemPackages = [cfg.package];
    programs.wine = {
      binfmt = true;
      enable = true;
      inherit (cfg) package;
    };
  };
}
