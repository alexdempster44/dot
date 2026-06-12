{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  cfg = config.custom.herdr;
in
{
  options.custom.herdr = {
    enable = lib.mkEnableOption "herdr-core (hc)";
    app.enable = lib.mkEnableOption "herdr-app, the GUI for herdr-core" // {
      default = osConfig.custom.profiles.desktop.enable;
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        home.packages = [ pkgs.herdr-core ];
      }

      (lib.mkIf cfg.app.enable {
        # TODO: drop the override once nixpkgs' herdr-desktop adds zstd itself;
        # without it, zstd-sys can't find libzstd.pc and the build fails.
        home.packages = [
          (pkgs.herdr-desktop.overrideAttrs (old: {
            buildInputs = old.buildInputs ++ [ pkgs.zstd ];
          }))
        ];
      })
    ]
  );
}
