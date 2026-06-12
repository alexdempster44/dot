{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.godot;

  godot = pkgs.godot_4_8;

  templatesVersion = lib.replaceStrings [ "-" ] [ "." ] godot.version;
in
{
  options.custom.godot.enable = lib.mkEnableOption "Godot";

  config = lib.mkIf cfg.enable {
    home.packages = [
      godot
      pkgs.gdtoolkit_4
    ];

    xdg.dataFile."godot/export_templates/${templatesVersion}".source =
      "${godot.export-templates-bin}/share/godot/export_templates/${templatesVersion}";
  };
}
