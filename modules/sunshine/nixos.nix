{
  config,
  lib,
  ...
}:

let
  cfg = config.custom.sunshine;

  # Sunshine derives every port it uses as an offset from a single base port.
  # https://docs.lizardbyte.dev/projects/sunshine/latest/md_docs_2configuration.html#port
  portsFrom = offsets: map (offset: config.services.sunshine.settings.port + offset) offsets;
in
{
  options.custom.sunshine.enable = lib.mkEnableOption "Sunshine remote desktop / game stream host for Moonlight";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.custom.tailscale.enable;
        message = "custom.sunshine reaches the host over the tailnet only, so custom.tailscale must be enabled.";
      }
    ];

    services.sunshine = {
      enable = true;
      autoStart = true;
      # Screen capture under Wayland goes through DRM/KMS, which needs CAP_SYS_ADMIN.
      capSysAdmin = true;
      # Firewall is opened per-interface below rather than on every interface.
      openFirewall = false;
    };

    networking.firewall.interfaces.tailscale0 = {
      allowedTCPPorts = portsFrom [
        (-5)
        0
        1
        21
      ];
      allowedUDPPorts = portsFrom [
        9
        10
        11
        13
        21
      ];
    };
  };
}
