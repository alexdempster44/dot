{
  custom = {
    profiles = {
      desktop.enable = true;
      dev.enable = true;
      gaming.enable = true;
    };

    fish.enable = true;
    nfs.mounts."Server/Projects" = "alexl-server:/home/alexl/Projects";
    ollama.enable = true;
    ssh.enable = true;
    steam.compat.enable = true;
    tailscale.enable = true;
    wireshark.enable = true;

    home.custom.battlenet.enable = true;
    home.custom.blender.enable = true;
    home.custom.godot.enable = true;
    home.custom.wallpapers = {
      width = 3440;
      height = 1440;
    };

    # Dual-boots with Windows, which needs Secure Boot on (Vanguard).
    # Keys must exist in /var/lib/sbctl before the first build; see README.
    secureboot.enable = true;
  };

  custom.machine = {
    timeZone = "Europe/London";
    defaultLocale = "en_GB";
    keyboardLayout = "us";
    rocm.enable = true;
    gpuId = "1002:744c";

    # Niri otherwise picks the 60 Hz preferred mode.
    outputs."PNP(AOC) U34G2G4R3 0x000052CA" = {
      mode = {
        width = 3440;
        height = 1440;
        refresh = 144.001;
      };
      variable-refresh-rate = "on-demand";
    };
  };

  boot.loader.systemd-boot.configurationLimit = 5;
}
