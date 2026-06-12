{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.custom.secureboot;
in
{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  options.custom.secureboot.enable = lib.mkEnableOption "Secure Boot via Lanzaboote (keys in /var/lib/sbctl)";

  config = lib.mkIf cfg.enable {
    # Lanzaboote installs its own signed systemd-boot in place of the stock one.
    boot.loader.systemd-boot.enable = lib.mkForce false;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };

    environment.systemPackages = [ pkgs.sbctl ];
  };
}
