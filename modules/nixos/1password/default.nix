{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.TM.programs._1password;
  inherit (lib) mkEnableOption mkIf optionals;
in {
  options.TM.programs._1password = {
    enable = mkEnableOption "1Password (CLI & GUI)";
    gui =
      mkEnableOption "the OpenSnitch rule for the 1Password GUI, the GUI itself is always installed"
      // {
        default = true;
      };
  };

  config = mkIf cfg.enable {
    environment.etc."1password/custom_allowed_browsers".text = "${pkgs.vivaldi}";
    programs = {
      _1password.enable = true;
      _1password-gui = {
        enable = true;
        polkitPolicyOwners = optionals config.TM.users.enable ["melody"];
      };
    };
  };
}
