{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.profiles;
  on = lib.mkDefault true;
in
{
  options.custom.profiles = {
    desktop.enable = lib.mkEnableOption "graphical desktop (Niri + Dux Shell) and desktop apps";
    dev.enable = lib.mkEnableOption "development toolchains and CLI tooling";
    gaming.enable = lib.mkEnableOption "Steam, Sunshine and Lutris";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.desktop.enable {
      custom = {
        audio.enable = on;
        bluetooth.enable = on;
        dux.enable = on;
        ime.japanese.enable = on;
        ld.graphical.enable = on;
        niri.enable = on;
        onepassword.enable = on;

        home.custom = {
          discord.enable = on;
          firefox.enable = on;
          ghostty.enable = on;
          media.enable = on;
          obsidian.enable = on;
          spotify.enable = on;
          wallpapers.enable = on;
        };
      };

      xdg.portal = {
        enable = true;
        xdgOpenUsePortal = true;
        extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      };
      security.polkit.enable = true;
      security.rtkit.enable = true;

      fonts.packages = with pkgs; [
        noto-fonts
        noto-fonts-color-emoji
        maple-mono.NF-CN-unhinted
      ];

      virtualisation.vmVariant.virtualisation.qemu.options = [
        "-vga none"
        "-device virtio-vga-gl"
        "-display gtk,gl=on,show-cursor=on"
      ];
    })

    (lib.mkIf cfg.dev.enable {
      custom = {
        android.enable = on;
        caddy.enable = on;
        docker.enable = on;
        ld.enable = on;

        home.custom = {
          claude-code = {
            enable = on;
            extras.enable = on;
          };
          cli.enable = on;
          db.enable = on;
          flutter.enable = on;
          gh.enable = on;
          git.enable = on;
          go.enable = on;
          herdr.enable = on;
          javascript.enable = on;
          mise.enable = on;
          neovim.enable = on;
          python.enable = on;
          rust.enable = on;
          ssh.enable = on;
          tmux.enable = on;
          vscode.enable = on;
        };
      };
    })

    (lib.mkIf cfg.gaming.enable {
      custom = {
        steam.enable = on;
        sunshine.enable = on;

        home.custom.lutris.enable = on;
      };
    })
  ];
}
