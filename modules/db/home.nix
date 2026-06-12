{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.db;
in
{
  options.custom.db.enable = lib.mkEnableOption "Database tooling";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      harlequin
    ];
  };
}
