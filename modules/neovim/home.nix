{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.custom.neovim;
  dotNeovim = inputs.dotNeovim.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  options.custom.neovim.enable = lib.mkEnableOption "Neovim";

  config = lib.mkIf cfg.enable {
    home.packages = [ dotNeovim ];

    home.sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };

    home.shellAliases = {
      vi = "nvim";
      vim = "nvim";
    };
  };
}
