{ config, lib, ... }:

let
  cfg = config.custom.keyd;
in
{
  options.custom.keyd.enable = lib.mkEnableOption "keyd key remapping";

  config = lib.mkIf cfg.enable {
    services.keyd = {
      enable = true;
      keyboards.default = {
        ids = [ "*" ];
        settings = {
          # Microsoft Copilot Macro
          main = {
            "leftmeta+leftshift+f23" = "rightcontrol";
          };

          global.chord_timeout = 10;
        };
      };
    };
  };
}
