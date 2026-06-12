{ pkgs, ... }:

{
  custom = {
    profiles = {
      desktop.enable = true;
      dev.enable = true;
      gaming.enable = true;
    };

    fish.enable = true;
    keyd.enable = true;
    nfs.mounts."Server/Projects" = "alexl-server:/home/alexl/Projects";
    ollama.enable = true;
    sensors.enable = true;
    ssh.enable = true;
    steam.compat.enable = true;
    tailscale.enable = true;
    wireshark.enable = true;

    home.custom = {
      blender.enable = true;
      godot.enable = true;
    };
  };

  custom.machine = {
    timeZone = "Europe/London";
    defaultLocale = "en_GB";
    keyboardLayout = "us";
    rocm.enable = true;
    battery = true;
  };

  # Reload asus_wmi/i8042 after resume, else the keyboard/hotkeys don't come back.
  powerManagement.resumeCommands = ''
    ${pkgs.kmod}/bin/modprobe -r asus_wmi i8042
    ${pkgs.kmod}/bin/modprobe i8042
    ${pkgs.kmod}/bin/modprobe asus_wmi
  '';

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "ignore";
  };

  # Stop USB devices dropping out under autosuspend.
  boot.kernelParams = [ "usbcore.autosuspend=-1" ];

  # Every wake from suspend powers the machine off (kernel 6.18.57+).
  # 6.18.57 backported part of 6.19's conversion of the ACPI button driver to
  # a platform driver, so udev autoloads tiny_power_button (built as =m in
  # nixpkgs) and it claims PNP0C0C:00. On the firmware's power-button notify
  # at resume it signals PID 1 with SIGRTMIN+4, i.e. an immediate poweroff
  # that bypasses logind. 6.18.60 makes tiny-power-button a platform driver
  # too, which only turns it into a load-order race with `button`.
  # Drop this once nixpkgs disables CONFIG_ACPI_TINY_POWER_BUTTON or the issue
  # is closed: https://github.com/NixOS/nixpkgs/issues/577729
  boot.blacklistedKernelModules = [ "tiny_power_button" ];
}
