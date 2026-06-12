{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.sensors;
in
{
  options.custom.sensors.enable = lib.mkEnableOption "Hardware sensors";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.lm_sensors ];
  };
}
