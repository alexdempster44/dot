{
  config,
  lib,
  me,
  ...
}:

let
  cfg = config.custom.ssh;

  machines = [
    "amp"
    "imp"
    "lpb"
    "lpc"
    "server"
    "wmb"
    "wpb"
    "wpc"
  ];

  machineBlock = machine: {
    name = "my.${machine}";
    value = {
      HostName = "${me.username}-${machine}";
      User = me.username;
    };
  };
in
{
  options.custom.ssh.enable = lib.mkEnableOption "SSH";

  config = lib.mkIf cfg.enable {
    # With 1Password, its desktop app is the agent.
    services.ssh-agent.enable = !config.custom.onepassword.enable;

    home.file.".ssh/allowed_signers" = lib.mkIf (me ? sshKey && me.sshKey != null) {
      text = "${me.email} ${me.sshKey}\n";
    };

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = lib.listToAttrs (map machineBlock machines);
    };
  };
}
