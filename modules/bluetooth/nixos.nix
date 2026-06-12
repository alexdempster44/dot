{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.bluetooth;
in
{
  options.custom.bluetooth.enable = lib.mkEnableOption "Bluetooth";

  config = lib.mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      package = pkgs.bluez.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./no-audio-hid-reconnect.patch ];
      });
      settings.Policy.ReconnectAttempts = 0;
    };
  };
}
