{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.steam;
in
{
  options.custom.steam.enable = lib.mkEnableOption "Steam";
  options.custom.steam.compat.enable =
    lib.mkEnableOption "Steam launch flags that work around broken dropdowns";

  config = lib.mkIf cfg.enable {
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;

      package = lib.mkIf cfg.compat.enable (
        pkgs.steam.override {
          extraArgs = "-cef-disable-gpu";
          extraEnv.XMODIFIERS = "";
        }
      );
    };

    programs.gamescope.enable = true;

    hardware.graphics.enable32Bit = true;
  };
}
