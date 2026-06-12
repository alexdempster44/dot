{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.rust;

  systemLibs = with pkgs; [
    alsa-lib
    udev
    wayland
    libxkbcommon
    vulkan-loader
    libx11
    libxcursor
    libxi
    libxrandr
  ];

  libVariables = {
    PKG_CONFIG_PATH = lib.makeSearchPathOutput "dev" "lib/pkgconfig" systemLibs;
    LD_LIBRARY_PATH = lib.makeLibraryPath systemLibs;
  };
in
{
  options.custom.rust.enable = lib.mkEnableOption "Rust toolchain";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      rustup
      gcc
      (lib.setPrio 20 clang)
      pkg-config
    ];

    home.sessionVariables = {
      RUSTUP_HOME = "$HOME/.rustup";
      CARGO_HOME = "$HOME/.cargo";
    }
    // libVariables;

    systemd.user.sessionVariables = libVariables;

    home.sessionPath = [ "$HOME/.cargo/bin" ];
  };
}
