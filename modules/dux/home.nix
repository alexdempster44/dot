{
  config,
  lib,
  pkgs,
  inputs,
  osConfig,
  ...
}:

let
  cfg = config.custom.dux;
  gpuId = osConfig.custom.machine.gpuId;
in
{
  imports = [
    inputs.dms.homeModules.dank-material-shell
    inputs.dms.homeModules.niri
  ];

  options.custom.dux.enable = lib.mkEnableOption "Dux Shell" // {
    default = osConfig.custom.dux.enable;
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.custom.niri.enable;
        message = "custom.dux requires custom.niri.enable (it spawns into the Niri session).";
      }
    ];

    programs.dank-material-shell = {
      enable = true;
      package = inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.dms-shell.overrideAttrs (old: {
        postInstall = old.postInstall + ''
          patch -d $out/share/quickshell/dms -p1 < ${./input-method-indicator.patch}
        '';
      });

      niri = {
        enableSpawn = true;
        enableKeybinds = true;
        includes.enable = false;
      };

      managePluginSettings = true;
      plugins =
        lib.optionalAttrs config.custom.docker.enable {
          dockerManager.src = inputs.dms-docker-manager;
        }
        // lib.optionalAttrs config.custom.claude-code.enable {
          claudeCodeUsage.src = inputs.dms-claudecode;
        };

      enableSystemMonitoring = true;
      enableDynamicTheming = true;
      enableClipboardPaste = true;
      enableVPN = true;
      enableCalendarEvents = true;
      enableAudioWavelength = true;

      settings = {
        currentThemeName = "dynamic";
        use24HourClock = false;
        useAutoLocation = true;

        # An empty list is dropped on load, which brings back the default
        # smart-auto-hide dock (it appears on empty workspaces).
        dockConfigs = [
          {
            id = "dock";
            name = "Dock";
            enabled = false;
          }
        ];

        barConfigs = [
          {
            id = "default";
            name = "Main Bar";
            enabled = true;
            leftWidgets = [
              "launcherButton"
              {
                id = "workspaceSwitcher";
                enabled = true;
                showWorkspaceApps = true;
                showWorkspaceIndex = true;
                showOccupiedWorkspacesOnly = true;
              }
              {
                id = "focusedWindow";
                enabled = true;
                focusedWindowCompactMode = true;
              }
            ];
            centerWidgets = [
              "music"
              "clock"
              "weather"
            ];
            rightWidgets =
              lib.optional config.custom.claude-code.enable "claudeCodeUsage"
              ++ lib.optional config.custom.docker.enable "dockerManager"
              ++ [
                "systemTray"
                {
                  id = "sysmon";
                  enabled = true;
                  popout = "processes";
                  metrics = [
                    {
                      device = "cpu";
                      vals = [ "usage" ];
                    }
                    {
                      device = "memory";
                      vals = [ "used" ];
                    }
                  ]
                  ++ lib.optional (gpuId != null) {
                    device = "gpu:${gpuId}";
                    vals = [
                      "usage"
                      "temp"
                    ];
                  };
                }
                "notificationButton"
              ]
              ++ lib.optional osConfig.custom.machine.battery "battery"
              ++ lib.optional osConfig.custom.tailscale.enable "vpn"
              ++ [ "controlCenterButton" ];
          }
        ];
      };

      session = {
        wallpaperCyclingEnabled = true;
        wallpaperCyclingMode = "interval";
        wallpaperCyclingInterval = 60 * 30; # 30 minutes
      }
      // lib.optionalAttrs (config.custom.wallpapers.enable && config.custom.wallpapers.files != [ ]) {
        wallpaperPath = "${config.home.homeDirectory}/Pictures/Wallpapers/${lib.head config.custom.wallpapers.files}";
      };
    };

    home.packages = [
      pkgs.nautilus
    ]
    ++ lib.optionals config.custom.claude-code.enable [
      pkgs.jq
      pkgs.curl
    ];
    home.file.".face".source = ../../assets/me.jpg;

    programs.niri.settings.binds = with config.lib.niri.actions; {
      "Mod+E".action = spawn "nautilus";
      "XF86AudioPlay" = {
        action = spawn "dms" "ipc" "call" "mpris" "playPause";
        allow-when-locked = true;
      };
      "XF86AudioPause" = {
        action = spawn "dms" "ipc" "call" "mpris" "pause";
        allow-when-locked = true;
      };
      "XF86AudioNext" = {
        action = spawn "dms" "ipc" "call" "mpris" "next";
        allow-when-locked = true;
      };
      "XF86AudioPrev" = {
        action = spawn "dms" "ipc" "call" "mpris" "previous";
        allow-when-locked = true;
      };
      "Mod+Shift+Slash" = {
        action = lib.mkForce (spawn "dms" "ipc" "call" "keybinds" "toggle" "niri");
        hotkey-overlay.title = "Show Keybinds";
      };
    };

    xdg.configFile.niri-config.target = lib.mkForce "niri/hm.kdl";
    xdg.configFile.niri-config-dms = {
      target = "niri/config.kdl";
      text = ''
        include "hm.kdl"
        include optional=true "dms/colors.kdl"
        include optional=true "dms/alttab.kdl"
      '';
    };
  };
}
