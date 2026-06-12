{
  config,
  lib,
  pkgs,
  me,
  ...
}:

let
  cfg = config.custom.wireshark;
in
{
  options.custom.wireshark.enable = lib.mkEnableOption "Wireshark packet capture";

  config = lib.mkIf cfg.enable {
    programs.wireshark = {
      enable = true;
      package = pkgs.wireshark;
    };

    environment.systemPackages = [
      pkgs.iw
      pkgs.aircrack-ng
    ];

    users.users.${me.username}.extraGroups = [ "wireshark" ];
  };
}
