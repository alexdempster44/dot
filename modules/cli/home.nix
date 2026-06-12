{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = config.custom.cli;
in
{
  options.custom.cli.enable = lib.mkEnableOption "CLI";

  config = lib.mkIf cfg.enable {
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    programs.bat.enable = true;

    home.packages = with pkgs; [
      fd
      watchexec
      (btop.override { rocmSupport = osConfig.custom.machine.rocm.enable; })
      tree
      dnsutils
      tokei
      librsvg
    ];
  };
}
