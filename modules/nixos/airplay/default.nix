{
  lib,
  config,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkMerge mkIf mkDefault;
  cfg = config.TM.airplay;
in {
  options.TM.airplay = {
    client = {
      enable = mkEnableOption "casting audio to airplay servers";
      latency = mkOption {
        default = null;
        description = "RAOP latency in ms, raise it if there are dropouts (EX: 500)";
      };
    };
  };

  config = mkMerge [
    (mkIf cfg.client.enable {
      services.avahi.enable = mkDefault true;
      services.pipewire = {
        # opens UDP ports 6001-6002
        raopOpenFirewall = mkDefault true;

        extraConfig.pipewire = {
          "10-airplay" = {
            "context.modules" = [
              ({
                  name = "libpipewire-module-raop-discover";
                }
                // (lib.optionalAttrs (cfg.client.latency != null) {
                  args."raop.latency.ms" = cfg.client.latency;
                }))
            ];
          };
        };
      };
    })
  ];
}
