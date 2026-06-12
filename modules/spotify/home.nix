{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.spotify;
in
{
  options.custom.spotify.enable = lib.mkEnableOption "Spotify";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      spotify
    ];
  };
}
