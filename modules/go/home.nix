{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.go;
in
{
  options.custom.go.enable = lib.mkEnableOption "Go toolchain";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      go
      gopls
      gotools
      go-tools
      delve
    ];

    home.sessionVariables = {
      GOPATH = "$HOME/.go";
    };

    home.sessionPath = [ "$HOME/.go/bin" ];
  };
}
