{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.TM.nvidia;
  # Has to be read out here, the specialisation turns offload off
  primeOffload = config.hardware.nvidia.prime.offload.enable;
  inherit (lib) mkEnableOption mkForce mkIf mkMerge;
in {
  options.TM.nvidia.nvkSpecialisation = mkEnableOption "an nvk boot entry using nouveau + NVK instead of the NVIDIA driver";

  # cfg.enable is off inside the specialisation, that's what stops it nesting
  config = mkIf (cfg.enable && cfg.nvkSpecialisation) {
    specialisation.nvk.configuration = mkMerge [
      {
        system.nixos.tags = ["nvk"];
        # Keeps autoUpgrade on this entry
        environment.etc.specialisation.text = "nvk";
        TM.nvidia.enable = mkForce false;
        # nixos-hardware still adds nvidia
        services.xserver.videoDrivers = mkForce ["modesetting"];
        # NVK needs GSP
        boot.kernelParams = ["nouveau.config=NvGspRm=1"];
        hardware.graphics = {
          package = pkgs.mesa-git;
          package32 = pkgs.pkgsi686Linux.mesa-git;
        };
      }
      (mkIf primeOffload {
        # nixos-hardware turns it on outside the nvidia gate, drops nvidia-offload from GAMEMODERUNEXEC
        hardware.nvidia.prime.offload.enable = mkForce false;
        environment.sessionVariables.GAMEMODERUNEXEC = "env DRI_PRIME=1";
      })
    ];
  };
}
