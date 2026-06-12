{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.vscode;
in
{
  options.custom.vscode.enable = lib.mkEnableOption "Visual Studio Code";

  config = lib.mkIf cfg.enable {
    programs.vscode = {
      enable = true;

      profiles.default = {
        enableUpdateCheck = false;
        enableExtensionUpdateCheck = false;

        userSettings = {
          # Telemetry
          "telemetry.telemetryLevel" = "off";
          "redhat.telemetry.enabled" = false;

          # First-run
          "workbench.startupEditor" = "none";
          "workbench.tips.enabled" = false;
          "workbench.welcomePage.walkthroughs.openOnInstall" = false;
          "update.showReleaseNotes" = false;
          "extensions.ignoreRecommendations" = true;

          # AI
          "chat.commandCenter.enabled" = false;
          "chat.agent.enabled" = false;
          "chat.detectParticipant.enabled" = false;
          "workbench.commandPalette.experimental.suggestCommands" = false;
          "github.copilot.enable"."*" = false;

          # Explorer
          "explorer.confirmDelete" = false;
          "explorer.confirmDragAndDrop" = false;

          # Font
          "editor.fontFamily" = "Maple Mono NF CN";
          "terminal.integrated.fontFamily" = "Maple Mono NF CN";

          # Theme
          "workbench.colorTheme" = "Catppuccin Mocha";
          "workbench.iconTheme" = "catppuccin-mocha";
        };

        extensions =
          with pkgs.vscode-extensions;
          [
            catppuccin.catppuccin-vsc
            catppuccin.catppuccin-vsc-icons
            jnoortheen.nix-ide
            graphql.vscode-graphql
            graphql.vscode-graphql-syntax
          ]
          ++ lib.optional config.custom.rust.enable rust-lang.rust-analyzer
          ++ lib.optionals config.custom.python.enable [
            ms-python.python
            charliermarsh.ruff
          ]
          ++ lib.optionals config.custom.javascript.enable [
            dbaeumer.vscode-eslint
            esbenp.prettier-vscode
            denoland.vscode-deno
          ]
          ++ lib.optionals config.custom.flutter.enable [
            dart-code.dart-code
            dart-code.flutter
          ];
      };
    };
  };
}
