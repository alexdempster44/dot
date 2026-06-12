{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.media;
in
{
  options.custom.media.enable = lib.mkEnableOption "media tools";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      imagemagick
      ffmpeg-full
    ];
  };
}
