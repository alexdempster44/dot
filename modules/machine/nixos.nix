{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.machine;
in
{
  options.custom.machine = {
    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
      example = "gb";
      description = "Keyboard layout";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "America/New_York";
      example = "Europe/London";
      description = "System time zone";
    };

    defaultLocale = lib.mkOption {
      type = lib.types.str;
      default = "en_US";
      example = "en_GB";
      description = "System locale";
    };

    outputs = lib.mkOption {
      type = lib.types.attrsOf lib.types.attrs;
      default = { };
      example = {
        "DP-1".mode = {
          width = 2560;
          height = 1440;
          refresh = 144.0;
        };
      };
      description = "Niri output settings, keyed by connector name or \"make model serial\".";
    };

    battery = lib.mkEnableOption "a battery (shows the battery widget in the shell bar)";

    gpuId = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "1002:744c";
      description = "PCI vendor:device id of the GPU to show in the shell's system monitor (see lspci -nn). Null hides it.";
    };

    rocm.enable = lib.mkEnableOption "ROCm / AMD GPU support";
  };

  config = lib.mkMerge [
    { services.xserver.xkb.layout = cfg.keyboardLayout; }

    (lib.mkIf cfg.rocm.enable {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = [ pkgs.rocmPackages.clr.icd ];
      };

      environment.systemPackages = with pkgs.rocmPackages; [
        rocminfo
        rocm-smi
      ];
    })
  ];
}
