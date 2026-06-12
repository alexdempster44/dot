{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = osConfig.custom.ime;

  inputMethod =
    fields:
    lib.generators.toINI { } {
      InputMethod = fields // {
        Configurable = "True";
      };
    };

  mozcConfig = pkgs.runCommand "mozc-config1.db" { nativeBuildInputs = [ pkgs.protobuf ]; } ''
    protoc --proto_path=${pkgs.mozc.src}/src/protocol --encode=mozc.config.Config config.proto > $out <<EOF
    use_auto_conversion: true
    suggestions_size: 9
    EOF
  '';
in
{
  config = lib.mkIf cfg.japanese.enable {
    xdg.dataFile = {
      "fcitx5/inputmethod/keyboard-${osConfig.custom.machine.keyboardLayout}.conf".text = inputMethod {
        Name = "English / 英語";
        Icon = "input-keyboard";
        Label = osConfig.custom.machine.keyboardLayout;
        LangCode = "en";
        Addon = "keyboard";
      };
      "fcitx5/inputmethod/mozc.conf".text = inputMethod {
        Name = "日本語 / Japanese";
        Icon = "fcitx_mozc";
        Label = "あ";
        LangCode = "ja";
        Addon = "mozc";
      };
    };

    xdg.configFile."mozc/config1.db" = {
      source = mozcConfig;
      force = true;
    };
  };
}
