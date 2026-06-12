{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.obsidian;
in
{
  options.custom.obsidian.enable = lib.mkEnableOption "Obsidian";

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.obsidian ];
  };
}
