{ config, lib, ... }:

let
  essentialServices = {
    sshd = config.services.openssh.enable;
    tailscaled = config.services.tailscale.enable;
  };

  protect = {
    OOMScoreAdjust = -900;
    ManagedOOMPreference = "avoid";
  };
in
{
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  boot.kernel.sysctl."vm.swappiness" = 100;

  systemd.oomd = {
    enable = true;
    enableRootSlice = true;
    enableSystemSlice = true;
    enableUserSlices = true;
    settings.OOM = {
      DefaultMemoryPressureLimit = "60%";
      DefaultMemoryPressureDurationSec = "20s";
    };
  };

  systemd.services = lib.mapAttrs (
    _: enabled: lib.mkIf enabled { serviceConfig = protect; }
  ) essentialServices;
}
