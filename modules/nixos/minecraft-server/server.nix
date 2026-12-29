{
  lib,
  config,
  pkgs,
  ...
}: let
  cfg = config.TM.server.services.minecraft;
  inherit
    (lib)
    mkDefault
    mkEnableOption
    mkForce
    mkIf
    mkOption
    types
    ;
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  version =
    builtins.replaceStrings
    [
      "."
      "\n"
    ]
    [
      "_"
      ""
    ]
    (builtins.readFile ./version);
in {
  options.TM.server.services.minecraft = {
    enable = mkEnableOption "the Minecraft server";
    autoStart = mkEnableOption "starting the Minecraft server at boot";
    eula = mkEnableOption "accepting the Minecraft EULA";
    openFirewall = mkEnableOption "opening the firewall for the Minecraft server";
    dataDir = mkOption {
      type = types.str;
      default = "/var/lib/TM/minecraft";
      description = "Not used, the server lives in services.minecraft-servers.dataDir/melody";
    };
    rcon = {
      port = mkOption {
        type = types.int;
        default = 51339;
        description = "Not used, RCON is disabled & the console goes through systemd's socket";
      };
    };
    image = mkOption {
      type = types.str;
      default = "itzg/minecraft-server:java17-alpine";
      description = "Not used, the server no longer runs in docker";
    };
    worldName = mkOption {
      type = types.str;
      default = "world";
      description = "Name of the world to use, also the directory it's in";
    };
    serverProperties = mkOption {
      type = types.attrsOf (types.oneOf [types.bool types.int types.str]);
      default = {};
      example = {
        difficulty = "hard";
        pvp = true;
      };
      description = "server.properties entries, merged over the module's defaults";
    };
    whitelist = mkOption {
      type = types.attrsOf types.str;
      default = {
        AnimeFetish = "0d1fef22-25f7-48a0-ae9b-135b50817e01";
        LovingMelody = "0d3b7ff3-198f-491c-b83f-02bcf2337924";
        archamad418 = "1996008d-5ed4-4e7a-948b-69b78e4b163f";
        Venecil = "2345bdc2-579b-48ba-9a71-d0f4c9a3ca3f";
        Berunkasuteru = "f2b3f075-d142-46e8-8752-2c6461b348cd";
        SmolBrainYasuo = "e5efa5f6-9be9-4e5a-ac2d-cae4eadb04f6";
      };
      description = "Whitelisted players (username -> UUID)";
    };
  };

  config = mkIf cfg.enable {
    # Already added by nix-topology, just set the name
    topology.self.services.nix-minecraft.name = mkForce "Minecraft (${cfg.worldName})";
    users.users.minecraft = {
      description = "Minecraft server service user";
      home = mkDefault cfg.dataDir;
      isSystemUser = true;
      group = config.users.groups.minecraft.name;
    };
    users.groups.minecraft = {};
    sops.secrets."Minecraft/server_properties/ops_list" = {
      sopsFile = lib.TM.get-secret-file "Minecraft/generic.yaml";
      owner = config.users.users.minecraft.name;
      reloadUnits = [
        "minecraft-server-melody.socket"
        "minecraft-server-melody.service"
      ];
      # Must live in the server's own directory (nix-minecraft: <dataDir>/<name>) to be read
      path = "${config.services.minecraft-servers.dataDir}/melody/ops.json";
    };
    services.minecraft-servers = {
      managementSystem = {
        tmux.enable = false;
        systemd-socket.enable = true;
      };
      enable = true;
      inherit (cfg) eula;
      servers.melody = {
        enable = true;
        inherit (cfg) autoStart;
        package = pkgs.minecraftServers."fabric-${version}";
        restart = "always";
        inherit (cfg) openFirewall;
        serverProperties =
          {
            motd = "Melody's Minecraft Server";
            difficulty = "normal";
            allow-nether = true;
            announce-player-achievements = false;
            generate-structures = true;
            snooper-enabled = false;
            pvp = false;
            allow-flight = true;
            enable-rcon = false;
            # nix-minecraft only writes whitelist.json, this enforces it
            white-list = true;
            world-name = cfg.worldName;
            level-name = cfg.worldName;
            enforce-secure-profile = false;
          }
          // cfg.serverProperties;
        inherit (cfg) whitelist;
        symlinks = {
          mods = let
            from-sources = mod: pkgs.fetchurl {inherit (sources.${mod}) url sha512;};
            to-source-list = mods:
              builtins.map (name: {
                inherit name;
                value = from-sources name;
              })
              mods;
          in
            pkgs.linkFarmFromDrvs "mods" (builtins.attrValues (builtins.listToAttrs (to-source-list [
              "VanillaRefresh"
              "Terralith"
              "Tectonic"
              # "Nullscape"
              "Incendium"
              "Balm"
              "NetherPortalFix"
              "ConcurrentChunkManagementEngine"
              "Krypton"
              "FabricAPI"
              "ClothConfigAPI"
              "ServerCore"
              "Lithium"
              "Gyser"
              "SoundPhysicsRemastered"
              "Sit!"
              "Vivecraft"
            ])));
        };
        files = {};
      };
    };
  };
}
