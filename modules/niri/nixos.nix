{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.custom.niri;
in
{
  imports = [ inputs.niri.nixosModules.niri ];

  options.custom.niri.enable = lib.mkEnableOption "Niri Wayland compositor";

  config = lib.mkIf cfg.enable {
    nixpkgs.overlays = [
      (final: prev: {
        libdisplay-info_0_2 = prev.libdisplay-info_0_3 // {
          version = "0.2.0";
        };
      })

      inputs.niri.overlays.niri
    ];

    programs.niri = {
      enable = true;
      package = pkgs.niri-unstable;
    };
  };
}
