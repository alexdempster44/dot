{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.lutris;
in
{
  options.custom.lutris.enable = lib.mkEnableOption "Lutris";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      umu-launcher # required by Lutris for Battle.net
      (lutris.override {
        extraPkgs = pkgs: [
          pkgs.wineWow64Packages.staging
          pkgs.winetricks
          pkgs.gamemode
          pkgs.mangohud
        ];
      })
    ];
  };
}
