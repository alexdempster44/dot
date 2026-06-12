{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.blender;
in
{
  options.custom.blender.enable = lib.mkEnableOption "Blender";

  config = lib.mkIf cfg.enable {
    home.packages = [ (pkgs.blender.override { rocmSupport = true; }) ];
  };
}
