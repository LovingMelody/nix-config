{lib, ...}: {
  TM = {
    home-profiles.desktop.enable = false;
    programs = {
      git.enable = true;
      _1password.enable = true;
    };
  };
  home.stateVersion = lib.TM.stateVersion.nixos;
}
