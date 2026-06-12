{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = config.custom.niri;
in
{
  options.custom.niri.enable = lib.mkEnableOption "Niri" // {
    default = osConfig.custom.niri.enable;
  };

  config = lib.mkIf cfg.enable {
    home.pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
      size = 24;
      gtk.enable = true;
    };

    gtk = {
      enable = true;
      iconTheme = {
        name = "Papirus-Dark";
        package = pkgs.papirus-icon-theme;
      };
    };

    programs.niri.settings = {
      prefer-no-csd = true;
      outputs = osConfig.custom.machine.outputs;
      hotkey-overlay.skip-at-startup = true;

      binds =
        with config.lib.niri.actions;
        let
          workspaceBinds = lib.foldl' (
            acc: n:
            acc
            // {
              "Mod+${toString n}".action = focus-workspace n;
              "Mod+Shift+${toString n}".action.move-window-to-workspace = n;
            }
          ) { } (lib.range 1 9);
        in
        {
          # Resizing
          "Mod+Minus".action = set-column-width "-10%";
          "Mod+Equal".action = set-column-width "+10%";
          "Mod+Shift+Minus".action = set-window-height "-10%";
          "Mod+Shift+Equal".action = set-window-height "+10%";
          "Mod+R".action = switch-preset-column-width;
          "Mod+Shift+R".action = switch-preset-window-height;
          "Mod+F".action = maximize-column;

          # Repositioning
          "Mod+Shift+Left".action = move-column-left;
          "Mod+Shift+Right".action = move-column-right;
          "Mod+Shift+Down".action = move-window-down;
          "Mod+Shift+Up".action = move-window-up;
          "Mod+BracketLeft".action = consume-or-expel-window-left;
          "Mod+BracketRight".action = consume-or-expel-window-right;
          "Mod+C".action = center-column;
          "Mod+Shift+F".action = fullscreen-window;
          "Mod+T".action = toggle-window-floating;

          # Focus
          "Mod+Left".action = focus-column-left;
          "Mod+Right".action = focus-column-right;
          "Mod+Up".action = focus-window-up;
          "Mod+Down".action = focus-window-down;

          # Launchers
          "Mod+Return".action = spawn "ghostty";
          "Mod+W".action = spawn "firefox-devedition";

          # Screenshots
          "Print".action = spawn "dms" "ipc" "call" "niri" "screenshotScreen";
          "Shift+Print".action = spawn "dms" "ipc" "call" "niri" "screenshotWindow";
          "Ctrl+Print".action = spawn "dms" "ipc" "call" "niri" "screenshot";

          # Essentials
          "Mod+Q".action = close-window;
          "Mod+Shift+E".action = quit;
          "Mod+Shift+Slash".action = show-hotkey-overlay;
        }
        // workspaceBinds;

      input = {
        keyboard.xkb.layout = osConfig.custom.machine.keyboardLayout;
        touchpad = {
          click-method = "clickfinger";
          tap = true;
        };
      };

      environment = {
        QT_QPA_PLATFORM = "wayland";
        NIXOS_OZONE_WL = "1";
      };

      xwayland-satellite = {
        enable = true;
        path = lib.getExe pkgs.xwayland-satellite;
      };

      window-rules = [
        {
          geometry-corner-radius =
            let
              r = 8.0;
            in
            {
              top-left = r;
              top-right = r;
              bottom-left = r;
              bottom-right = r;
            };
          clip-to-geometry = true;
        }
      ];
    };
  };
}
