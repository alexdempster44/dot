{ config, lib, ... }:

let
  cfg = config.custom.ghostty;
in
{
  options.custom.ghostty.enable = lib.mkEnableOption "Ghostty";

  config = lib.mkIf cfg.enable {
    programs.ghostty = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        theme = "Catppuccin Mocha";
        font-family = "Maple Mono NF CN";
        font-size = 10;
        window-padding-x = 8;
        window-padding-y = 8;
        mouse-scroll-multiplier = "precision:0.2,discrete:1";

        keybind = map (n: "ctrl+${toString n}=csi:${toString (48 + n)};5u") (lib.range 1 9);
      };
    };
  };
}
