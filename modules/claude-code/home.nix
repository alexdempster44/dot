{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.claude-code;

  statusline = pkgs.writeShellScriptBin "claude-statusline" ''
    export PATH=${
      lib.makeBinPath (
        with pkgs;
        [
          jq
          gawk
          coreutils
        ]
      )
    }''${PATH:+:$PATH}
    ${builtins.readFile ../../assets/claude-code/statusline.sh}
  '';
in
{
  options.custom.claude-code = {
    enable = lib.mkEnableOption "Claude Code";
    extras.enable = lib.mkEnableOption "Claude Code shell aliases and status line";
  };

  config = lib.mkIf cfg.enable {
    programs.claude-code = {
      enable = true;
      mutableSettings = true;

      context = ../../assets/claude-code/CLAUDE.md;

      settings = {
        model = "sonnet";
        advisorModel = "opus";
        permissions.defaultMode = "auto";
        tui = "fullscreen";
        autoMemoryEnabled = false;
      }
      // lib.optionalAttrs cfg.extras.enable {
        statusLine = {
          type = "command";
          command = lib.getExe statusline;
          padding = 0;
        };
      };

      lspServers = {
        gopls = {
          command = lib.getExe pkgs.gopls;
          extensionToLanguage.".go" = "go";
        };
        lua = {
          command = lib.getExe pkgs.lua-language-server;
          extensionToLanguage.".lua" = "lua";
        };
        nil = {
          command = lib.getExe pkgs.nil;
          extensionToLanguage.".nix" = "nix";
        };
        pyright = {
          command = lib.getExe' pkgs.pyright "pyright-langserver";
          args = [ "--stdio" ];
          extensionToLanguage = {
            ".py" = "python";
            ".pyi" = "python";
          };
        };
        rust-analyzer = {
          command = lib.getExe pkgs.rust-analyzer;
          extensionToLanguage.".rs" = "rust";
        };
        typescript = {
          command = lib.getExe pkgs.typescript-language-server;
          args = [ "--stdio" ];
          extensionToLanguage = {
            ".ts" = "typescript";
            ".tsx" = "typescriptreact";
            ".js" = "javascript";
            ".jsx" = "javascriptreact";
            ".mts" = "typescript";
            ".cts" = "typescript";
            ".mjs" = "javascript";
            ".cjs" = "javascript";
          };
        };
      };
    };

    xdg.mimeApps.defaultApplications."x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";

    home.packages =
      (with pkgs; [
        chromium
      ])
      ++ lib.optionals cfg.extras.enable [
        statusline
      ];

    programs.fish = lib.mkIf cfg.extras.enable {
      shellAliases = {
        c = "claude";
        cc = "claude --continue";
      };
    };
  };
}
