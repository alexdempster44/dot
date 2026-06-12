{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.ime;
  font = "Maple Mono NF CN 12";
  layout = "keyboard-${config.custom.machine.keyboardLayout}";

  languages = {
    japanese = {
      addon = pkgs.fcitx5-mozc;
      engine = "mozc";
    };
    chinese = {
      addon = pkgs.qt6Packages.fcitx5-chinese-addons;
      engine = "pinyin";
    };
    korean = {
      addon = pkgs.fcitx5-hangul;
      engine = "hangul";
    };
  };

  enabled = lib.filterAttrs (name: _: cfg.${name}.enable) languages;
  engines = [ layout ] ++ lib.mapAttrsToList (_: language: language.engine) enabled;
in
{
  options.custom.ime = lib.mapAttrs (name: _: {
    enable = lib.mkEnableOption "${name} input method";
  }) languages;

  config = lib.mkIf (enabled != { }) {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = [ pkgs.fcitx5-gtk ] ++ lib.mapAttrsToList (_: language: language.addon) enabled;
        settings = {
          addons.classicui.globalSection = {
            Font = font;
            MenuFont = font;
            TrayFont = font;
          };
          inputMethod = {
            GroupOrder."0" = "Default";
            "Groups/0" = {
              Name = "Default";
              "Default Layout" = config.custom.machine.keyboardLayout;
              DefaultIM = layout;
            };
          }
          // lib.listToAttrs (
            lib.imap0 (
              index: engine: lib.nameValuePair "Groups/0/Items/${toString index}" { Name = engine; }
            ) engines
          );
        };
      };
    };

    fonts.packages = [ pkgs.noto-fonts-cjk-sans ];
  };
}
