{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.ld;
in
{
  options.custom.ld = {
    enable = lib.mkEnableOption "nix-ld";
    graphical.enable = lib.mkEnableOption "GUI, graphics and audio libraries for nix-ld";
  };

  config = lib.mkIf cfg.enable {
    programs.nix-ld = {
      enable = true;
      libraries =
        with pkgs;
        [
          expat
          libffi
          icu
          sqlite
          dbus
          libsecret
          libusb1
          gmp
          ncurses
          readline
        ]
        ++ lib.optionals cfg.graphical.enable [
          libnotify

          gtk3
          gtk4
          webkitgtk_4_1
          libsoup_3
          glib
          glib-networking
          cairo
          pango
          harfbuzz
          at-spi2-core
          gdk-pixbuf
          fontconfig
          freetype
          libpng
          libjpeg
          libappindicator-gtk3

          libglvnd
          vulkan-loader
          mesa
          libgbm
          libdrm
          libva
          libxkbcommon
          wayland

          libx11
          libxext
          libxrender
          libxrandr
          libxi
          libxcursor
          libxfixes
          libxcomposite
          libxdamage
          libxtst
          libxscrnsaver
          libxinerama
          libxcb
          libxshmfence

          alsa-lib
          libpulseaudio
          pipewire

          nss
          nspr
          cups
          SDL2
        ];
    };

    environment.systemPackages = with pkgs; [
      gcc
      gnumake
      binutils
      pkg-config
      cmake
    ];
  };
}
