{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = config.custom.android;
  sdkRoot = "${config.home.homeDirectory}/Android/Sdk";
in
{
  options.custom.android.enable = lib.mkEnableOption "Android toolchain" // {
    default = osConfig.custom.android.enable;
  };

  config = {
    home.packages = lib.mkIf cfg.enable (
      with pkgs;
      [
        android-studio
        android-tools
        jdk17
      ]
    );

    home.sessionVariables = lib.mkIf cfg.enable {
      ANDROID_HOME = sdkRoot;
      ANDROID_SDK_ROOT = sdkRoot;
    };
  };
}
