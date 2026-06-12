{
  config,
  lib,
  pkgs,
  inputs,
  me,
  ...
}:

let
  cfg = config.custom.fish;
in
{
  options.custom.fish.enable = lib.mkEnableOption "Fish shell";

  config = lib.mkIf cfg.enable {
    programs.fish = {
      enable = true;
      package = inputs.dotFish.packages.${pkgs.stdenv.hostPlatform.system}.default;
    };

    users.users.${me.username}.shell = config.programs.fish.package;
  };
}
