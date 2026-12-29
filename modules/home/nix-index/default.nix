{
  config,
  lib,
  ...
}: let
  cfg = config.TM.programs.nix-index;
  inherit (lib) mkEnableOption mkIf;
in {
  options.TM.programs.nix-index.enable =
    mkEnableOption "nix-index, a files database for nixpkgs (used by comma)"
    // {
      default = true;
    };
  config = mkIf cfg.enable {
    programs.nix-index.enable = true;
    programs.nix-index-database.comma.enable = true;
  };
}
