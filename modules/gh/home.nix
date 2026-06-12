{
  config,
  lib,
  ...
}:

let
  cfg = config.custom.gh;
in
{
  options.custom.gh.enable = lib.mkEnableOption "GitHub CLI";

  config = lib.mkIf cfg.enable {
    programs.gh = {
      enable = true;
      gitCredentialHelper.enable = true;
      settings = {
        git_protocol = if config.custom.ssh.enable then "ssh" else "https";
        prompt = "enabled";
      };
    };
  };
}
