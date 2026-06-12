{
  config,
  lib,
  me,
  ...
}:

let
  cfg = config.custom.ssh;
  # Tailscale CGNAT IPv4 range and ULA IPv6 prefix
  tailscaleRanges = [
    "100.64.0.0/10"
    "fd7a:115c:a1e0::/48"
  ];
in
{
  options.custom.ssh = {
    enable = lib.mkEnableOption "OpenSSH server";
    passwordAuthentication = lib.mkEnableOption "password authentication for connections from Tailscale addresses";
  };

  config = lib.mkIf cfg.enable {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
      extraConfig = lib.mkIf cfg.passwordAuthentication ''
        Match Address ${lib.concatStringsSep "," tailscaleRanges}
          PasswordAuthentication yes
          KbdInteractiveAuthentication yes
      '';
    };

    security.pam.services.sshd.unixAuth = lib.mkIf cfg.passwordAuthentication (lib.mkForce true);

    users.users.${me.username}.openssh.authorizedKeys.keys = lib.optional (
      me ? sshKey && me.sshKey != null
    ) me.sshKey;
  };
}
