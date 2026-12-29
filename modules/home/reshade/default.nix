# To be based on https://github.com/kevinlekiller/reshade-steam-proton
{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.TM.reshade;
  inherit (lib) mkEnableOption mkIf mkOption;
in {
  options.TM.reshade = {
    enable = mkEnableOption "linking ReShade & shaders into ~/.ReShade";
    packages = {
      standard = mkOption {
        default = pkgs.reshade;
        description = "ReShade without addons";
      };
      full = mkOption {
        default = pkgs.reshade-full;
        description = "ReShade with addons";
      };
    };
    shaders = mkOption {
      # gposingway ships qUINT too. pkgs.quint is something else (a specification language)
      default = [
        {
          name = "gposingway";
          source = pkgs.gposingway;
        }
      ];
      description = "Shaders to link into ~/.ReShade/shaders, a list of { name, source }";
    };
  };

  config = mkIf cfg.enable {
    home.file =
      {
        ".ReShade/full".source = cfg.packages.full;
        ".ReShade/standard".source = cfg.packages.standard;
      }
      // (builtins.listToAttrs (
        builtins.map (shader: {
          name = ".ReShade/shaders/${shader.name}";
          value = {
            inherit (shader) source;
          };
        })
        cfg.shaders
      ));

    # TODO: Take an array of attrs ({ name = str; source=package;}), put them .ReShade/shaders/{name}
  };
}
