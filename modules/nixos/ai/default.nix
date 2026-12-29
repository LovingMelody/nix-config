{
  config,
  lib,
  ...
}: let
  cfg = config.TM.services.ai;
  inherit
    (lib)
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;
in {
  options.TM.services.ai = {
    ollama = {
      enable = mkEnableOption "Ollama";
      openFirewall = mkEnableOption "opening the firewall for Ollama";
      port = mkOption {
        type = types.int;
        default = 11434;
        description = "Port ollama listens on";
      };
      host = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "Address ollama listens on";
      };
      models = mkOption {
        type = types.listOf types.str;
        description = "Models to download when ollama starts";
        default = [
          "deepseek-r1"
          "phi4"
          "dolphin3"
        ];
      };
    };
    open-webui = {
      enable = mkEnableOption "Open WebUI";
      openFirewall = mkEnableOption "opening the firewall for Open WebUI";
      port = mkOption {
        type = types.int;
        default = 25398;
        description = "Port Open WebUI listens on";
      };
      host = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "Address Open WebUI listens on";
      };
      environment = mkOption {
        type = types.attrsOf types.str;
        default = {
          ANONYMIZED_TELEMETRY = "False";
          DO_NOT_TRACK = "True";
          SCARF_NO_ANALYTICS = "True";
          OLLAMA_API_BASE_URL =
            if cfg.ollama.enable
            then "http://${cfg.ollama.host}:${toString cfg.ollama.port}"
            else "";
        };
        description = "Environment variables for Open WebUI, setting this replaces the defaults";
      };
    };
  };
  config = mkMerge [
    (mkIf cfg.ollama.enable {
      topology.self.services.ollama = {
        hidden = false;
        info = "${cfg.ollama.host}:${toString cfg.ollama.port}";
        name = "Ollama";
      };
      services.ollama = {
        inherit
          (cfg.ollama)
          enable
          openFirewall
          port
          host
          ;
        loadModels = cfg.ollama.models;
      };
    })
    (mkIf cfg.open-webui.enable {
      topology.self.services.open-webui = {
        hidden = false;
        info = "AI Web Interface: ${cfg.open-webui.host}:${toString cfg.open-webui.port}";
        name = "Open WebUI";
      };
      services.open-webui = {
        inherit
          (cfg.open-webui)
          enable
          openFirewall
          port
          host
          environment
          ;
      };
    })
  ];
}
