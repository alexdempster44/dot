{
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-base.nix" ];

  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
  boot.lanzaboote.enable = lib.mkForce false;

  image.fileName = lib.mkForce "nixos-${config.networking.hostName}.iso";
}
