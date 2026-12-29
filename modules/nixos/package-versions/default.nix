{
  lib,
  config,
  ...
}: let
  cfg = config.TM.current-system-packages;
  inherit (lib) mkEnableOption mkIf;
in {
  options.TM.current-system-packages = {
    enable =
      mkEnableOption "a list of installed packages & versions in /etc/current-system-packages"
      // {
        default = false;
      };
  };

  config = mkIf cfg.enable {
    environment.etc.current-system-packages.text = let
      packages = builtins.map (p: "${p.name}") config.environment.systemPackages;
      sortedUnique = builtins.sort builtins.lessThan (lib.unique packages);
      formatted = builtins.concatStringsSep "\n" sortedUnique;
    in
      formatted;
  };
}
