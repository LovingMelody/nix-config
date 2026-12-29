{
  lib,
  config,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkDefault mkOption mkIf optionals;
  cfg = config.TM.vr;
in {
  options.TM.vr = {
    enable = mkEnableOption "VR, streams with ALVR unless useWivrn is set";
    patchKernel = mkEnableOption "the amdgpu kernel patch that lets VR compositors use high priority contexts without CAP_SYS_NICE";
    useWivrn = mkEnableOption "WiVRn instead of ALVR" // {default = false;};
    autoStart = mkEnableOption "starting WiVRn on login";
    apk = mkOption {
      default = let
        info = builtins.fromJSON (builtins.readFile ./wivrn-apk.json);
      in
        pkgs.fetchurl {
          inherit (info) url hash;
        };
      readOnly = true;
      description = "WiVRn APK for the headset, same version as the server. Updated by update-script.sh";
    };
  };

  config = mkIf cfg.enable {
    services.wivrn = {
      enable = cfg.useWivrn;
      openFirewall = true;
      autoStart = mkDefault cfg.autoStart;
      steam = {
        importOXRRuntimes = mkDefault true;
        inherit (config.programs.steam) package;
      };
      config = {
        enable = true;
      };
    };
    programs.alvr = {
      enable = ! cfg.useWivrn;
      openFirewall = true;
    };
    environment.systemPackages = [pkgs.wayvr];
    boot.kernelPatches = optionals cfg.patchKernel [
      {
        name = "amdgpu-ignore-ctx-privileges";
        patch = pkgs.fetchpatch {
          name = "cap_sys_nice_begone.patch";
          url = "https://github.com/Frogging-Family/community-patches/raw/master/linux61-tkg/cap_sys_nice_begone.mypatch";
          hash = "sha256-Y3a0+x2xvHsfLax/uwycdJf3xLxvVfkfDVqjkxNaYEo=";
        };
      }
    ];
  };
}
