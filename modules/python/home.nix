{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.python;
in
{
  options.custom.python.enable = lib.mkEnableOption "Python toolchain";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      python3
      uv
      ruff
      pyright
    ];

    home.sessionPath = [ "$HOME/.local/bin" ];
  };
}
