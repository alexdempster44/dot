{
  config,
  lib,
  osConfig,
  ...
}:

let
  cfg = config.custom.mise;
in
{
  options.custom.mise.enable = lib.mkEnableOption "Mise";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = osConfig.custom.ld.enable;
        message = "custom.mise requires custom.ld.enable (nix-ld) for running tools' dynamically linked executables.";
      }
    ];

    programs.mise = {
      enable = true;
      enableFishIntegration = config.custom.fish.enable;
      mutableSettings = true;
      globalConfig.settings.all_compile = false;
    };
  };
}
