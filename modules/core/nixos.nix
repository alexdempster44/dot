{
  config,
  lib,
  pkgs,
  ...
}:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  nixpkgs.config.allowUnfree = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  networking.networkmanager.enable = true;

  time.timeZone = config.custom.machine.timeZone;
  i18n.defaultLocale = "${config.custom.machine.defaultLocale}.UTF-8";
  console.keyMap = config.custom.machine.keyboardLayout;

  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    curl
    just
    jq
    zip
    unzip
    ripgrep
    ghostty.terminfo
  ];

  system.stateVersion = "26.11";
}
