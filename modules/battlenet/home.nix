{
  config,
  lib,
  ...
}:

let
  cfg = config.custom.battlenet;
in
{
  options.custom.battlenet.enable = lib.mkEnableOption "Battle.net (via Lutris)";

  config = lib.mkIf cfg.enable {
    custom.lutris.enable = true;

    xdg.desktopEntries.battlenet = {
      name = "Battle.net";
      comment = "Install or launch Battle.net through Lutris";
      exec = "lutris lutris:battlenet";
      icon = "lutris";
      terminal = false;
      categories = [ "Game" ];
    };
  };
}
