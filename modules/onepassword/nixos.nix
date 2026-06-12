{
  config,
  lib,
  me,
  ...
}:

let
  cfg = config.custom.onepassword;
in
{
  options.custom.onepassword.enable = lib.mkEnableOption "1Password";

  config = lib.mkIf cfg.enable {
    programs._1password.enable = true;

    programs._1password-gui = {
      enable = true;
      polkitPolicyOwners = [ me.username ];
    };

    services.gnome.gcr-ssh-agent.enable = false;
  };
}
