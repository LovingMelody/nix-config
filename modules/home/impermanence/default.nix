{
  config,
  lib,
  ...
}: let
  cfg = config.TM.impermanence;
  inherit (lib) mkIf mkEnableOption;
  inherit (config.TM.libExtra) fromOS;
in {
  options.TM.impermanence = {
    enable =
      mkEnableOption "impermanence, does nothing yet (the NixOS module handles melody's files)"
      // {
        default = fromOS ["impermanence" "enable"] false;
      };
  };

  config = mkIf cfg.enable {};
}
