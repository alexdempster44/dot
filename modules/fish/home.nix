{
  config,
  lib,
  osConfig,
  ...
}:

let
  cfg = config.custom.fish;
in
{
  options.custom.fish.enable = lib.mkEnableOption "Fish shell" // {
    default = osConfig.custom.fish.enable;
  };

  config = {
    home.activation.createUserDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p \
        "$HOME/Documents" \
        "$HOME/Downloads" \
        "$HOME/Projects"
    '';

    programs.fish = lib.mkIf cfg.enable {
      enable = true;
      package = osConfig.programs.fish.package;
    };
  };
}
