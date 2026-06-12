{
  config,
  lib,
  inputs,
  me,
  pkgs,
  ...
}:

let
  cfg = config.custom.dux;
  greeterDir = "/var/lib/dms-greeter";
  jq = lib.getExe pkgs.jq;
  ffmpeg = lib.getExe pkgs.ffmpeg;
in
{
  imports = [ inputs.dank-greeter.nixosModules.default ];

  options.custom.dux.enable = lib.mkEnableOption "Dux Shell";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.custom.niri.enable;
        message = "custom.dux requires custom.niri.enable (it logs into the Niri session).";
      }
    ];

    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;
    services.accounts-daemon.enable = true;
    services.gvfs.enable = true;
    services.udisks2.enable = true;

    i18n.inputMethod.fcitx5.settings = {
      globalOptions.Behavior.ShowInputMethodInformation = "False";
      addons.classicui.globalSection = {
        Theme = "dms";
        DarkTheme = "dms";
      };
    };

    systemd.services.greetd.preStart = lib.mkAfter ''
      cd ${greeterDir}
      if [ -f wallpaper ] && [ -f session.json ] && ${ffmpeg} -y -loglevel error -i wallpaper -frames:v 1 -update 1 wallpaper.jpg; then
        ${jq} '.wallpaperPath = "${greeterDir}/wallpaper.jpg"' session.json > session.tmp
        mv session.tmp session.json
        chown greeter: session.json wallpaper.jpg
      fi
    '';

    programs.dms-greeter = {
      enable = true;
      compositor.name = "niri";

      configHome = config.users.users.${me.username}.home;
      compositor.customConfig = ''
        hotkey-overlay {
            skip-at-startup
        }

        environment {
            DMS_RUN_GREETER "1"
        }

        input {
            keyboard {
                xkb {
                    layout "${config.custom.machine.keyboardLayout}"
                }
            }
        }
      '';
    };
  };
}
