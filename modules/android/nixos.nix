{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.android;
in
{
  options.custom.android.enable = lib.mkEnableOption "Android toolchain";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.android-tools ];
  };
}
