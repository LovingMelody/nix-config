{lib, ...}: {
  services.linux-wallpaperengine = {
    enable = false;
    wallpapers = [
      {
        monitor = "DP-1";
        wallpaperId = "3039965096"; # left
      }
      {
        monitor = "DP-3";
        wallpaperId = "3039965096"; # right
      }
    ];
  };
  programs = {
    direnv.enable = true;
  };
  TM = {
    gaming.enable = true;
    home-profiles.desktop.enable = true;
    impermanence.enable = true;
    programs.git.enable = true;
  };
  home.stateVersion = lib.TM.stateVersion.nixos;
}
