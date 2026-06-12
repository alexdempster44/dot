{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = config.custom.docker;
in
{
  options.custom.docker.enable = lib.mkEnableOption "Docker" // {
    default = osConfig.custom.docker.enable;
  };

  config = {
    home.packages = lib.mkIf cfg.enable (
      with pkgs;
      [
        docker-compose
        lazydocker
      ]
    );
  };
}
