# Enable tailscale config
{
  lib,
  config,
  ...
}: let
  cfg = config.TM.networking.tailscale;
  inherit
    (lib)
    boolToString
    mkDefault
    mkOption
    mkEnableOption
    mkMerge
    mkIf
    types
    optional
    ;
in {
  options.TM.networking.tailscale = {
    enable = mkEnableOption "Tailscale" // {default = true;};
    manageSSH =
      mkEnableOption "Tailscale SSH, turning this off also disables it on the node"
      // {
        default = true;
      };
    userManaged = {
      enable = mkEnableOption "letting a user manage tailscale without root" // {default = config.TM.isGui;};
      user = mkOption {
        type = types.str;
        default = "melody";
        description = "User allowed to run tailscale without root (--operator)";
      };
    };
    autoConnect = mkEnableOption "connecting to tailscale with an auth key from sops" // {default = config.TM.knowsHiddenMove;};
  };

  config = let
    key = "Networking/TailScale/AuthKey";
    flags =
      [
        "--accept-dns=false"
        "--ssh=${boolToString cfg.manageSSH}"
      ]
      ++ optional cfg.userManaged.enable "--operator=${cfg.userManaged.user}";
  in
    mkIf cfg.enable (mkMerge [
      {
        topology.networks.tailScale = {
          name = "TailScale";
          cidrv4 = "100.64.0.0/10";
          cidrv6 = "fd7a:115c:a1e0::/48";
        };
        topology.self.interfaces.${config.services.tailscale.interfaceName} = {
          network = "tailScale";
          virtual = true;
          type = "tailscale";
        };
        services = {
          tailscale = {
            enable = true;
            extraSetFlags = flags;
            # Reauthentication requires all non-default settings.
            extraUpFlags = flags;
            useRoutingFeatures = mkDefault "both";
          };
          resolved = {
            enable = mkDefault true;
          };
        };
        networking.firewall = {
          trustedInterfaces = ["tailscale0"];
          checkReversePath = "loose";
          allowedUDPPorts = [config.services.tailscale.port];
        };
        systemd.services.tailscale-resolved-dns = {
          description = "Register Tailscale DNS with systemd-resolved";

          after = ["tailscaled.service" "sys-subsystem-net-devices-tailscale0.device"];
          bindsTo = ["sys-subsystem-net-devices-tailscale0.device"];
          wantedBy = ["sys-subsystem-net-devices-tailscale0.device"];

          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };

          script = let
            resolvectl = lib.getExe' config.systemd.package "resolvectl";
          in ''
            ${resolvectl} dns tailscale0 '100.100.100.100' 'fd7a:115c:a1e0::53'
            ${resolvectl} domain tailscale0 '~ts.net'
          '';
        };
      }
      (mkIf cfg.autoConnect {
        sops.secrets."${key}" = {
          owner = config.users.users.root.name;
          restartUnits = ["tailscaled-autoconnect.service"];

          sopsFile =
            if config.TM.knowsHiddenMove
            then config.sops.defaultSopsFile
            else lib.TM.get-secret-file "hosts/${config.networking.hostName}/tailscale.yaml";
        };

        # Autoconnect
        services.tailscale.authKeyFile = config.sops.secrets."${key}".path;
      })
    ]);
}
