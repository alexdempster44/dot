{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.javascript;
in
{
  options.custom.javascript.enable = lib.mkEnableOption "JavaScript/TypeScript toolchain";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      nodejs_26
      bun
      deno
      typescript
      typescript-language-server
      pnpm
      yarn
      prettier
    ];

    home.sessionVariables = {
      NPM_CONFIG_PREFIX = "$HOME/.npm-global";
    };

    home.sessionPath = [ "$HOME/.npm-global/bin" ];
  };
}
