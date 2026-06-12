{
  config,
  lib,
  me,
  ...
}:

let
  cfg = config.custom.docker;
in
{
  options.custom.docker.enable = lib.mkEnableOption "Docker container runtime";

  config = lib.mkIf cfg.enable {
    virtualisation.docker = {
      enable = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };

    networking.firewall.trustedInterfaces = [ "docker0" ];

    users.users.${me.username}.extraGroups = [ "docker" ];
  };
}
