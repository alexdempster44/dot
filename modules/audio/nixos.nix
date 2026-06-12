{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.audio;
in
{
  options.custom.audio.enable = lib.mkEnableOption "PipeWire audio";

  config = lib.mkIf cfg.enable {
    services.pulseaudio.enable = false;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    environment.systemPackages = [ pkgs.pipewire.jack ];
  };
}
