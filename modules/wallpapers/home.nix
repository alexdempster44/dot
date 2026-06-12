{
  config,
  lib,
  ...
}:

let
  cfg = config.custom.wallpapers;

  # Videos are rendered on the GPU outside the Nix build (`just wallpapers`)
  # and committed, one directory per resolution.
  directory = ./videos + "/${toString cfg.width}x${toString cfg.height}";
  available = builtins.pathExists directory;
in
{
  options.custom.wallpapers = {
    enable = lib.mkEnableOption "Wallpapers";

    width = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2560;
      description = "Width in pixels of the wallpapers to use; match the monitor";
    };

    height = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1440;
      description = "Height in pixels of the wallpapers to use; match the monitor";
    };

    files = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      readOnly = true;
      default = lib.optionals available (
        lib.sort lib.lessThan (lib.attrNames (builtins.readDir directory))
      );
      description = "File names of the committed wallpapers for this resolution";
    };
  };

  config = lib.mkIf cfg.enable {
    warnings = lib.optional (!available) ''
      No wallpapers for ${toString cfg.width}x${toString cfg.height}: run `just wallpapers` and commit modules/wallpapers/videos.
    '';

    home.file."Pictures/Wallpapers" = lib.mkIf available {
      source = directory;
      recursive = true;
    };
  };
}
