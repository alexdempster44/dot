{
  config,
  lib,
  osConfig,
  ...
}:

let
  cfg = config.custom.onepassword;
in
{
  options.custom.onepassword.enable = lib.mkEnableOption "1Password" // {
    default = osConfig.custom.onepassword.enable;
  };

  config = lib.mkIf cfg.enable {

    home.sessionVariables = lib.mkIf config.custom.ssh.enable {
      SSH_AUTH_SOCK = "$HOME/.1password/agent.sock";
    };

    programs.niri.settings.spawn-at-startup = lib.mkIf config.custom.niri.enable [
      {
        command = [
          "1password"
          "--silent"
        ];
      }
    ];
  };
}
