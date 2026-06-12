{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.flutter;
in
{
  options.custom.flutter.enable = lib.mkEnableOption "Flutter";

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.fvm ];
    home.sessionVariables.FLUTTER_SUPPRESS_ANALYTICS = "true";
  };
}
