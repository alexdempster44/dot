{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.discord;
in
{
  options.custom.discord.enable = lib.mkEnableOption "Discord";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      discord
    ];
  };
}
