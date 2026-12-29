{
  config,
  lib,
  ...
}: let
  cfg = config.TM.programs.fzf;
  inherit (lib) mkEnableOption mkIf;
in {
  options.TM.programs.fzf.enable =
    mkEnableOption "fzf, a command-line fuzzy finder"
    // {
      default = true;
    };

  config = mkIf cfg.enable {programs.fzf.enable = true;};
}
