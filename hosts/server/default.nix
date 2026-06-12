{
  custom = {
    caddy = {
      cloudflare = {
        enable = true;
        keys."yellowbird.email" = "CLOUDFLARE_API_TOKEN_YELLOWBIRD";
      };
      proxies.dev = {
        domain = "dev.alex.dempster.me";
        path = "/";
        upstreamPort = 8080;
        dropCookies = true;
      };
      proxies.yellowbird = {
        domain = "alexl-test.yellowbird.email";
        path = "/";
        upstreamPort = 5173;
      };
    };
    docker.enable = true;
    fish.enable = true;
    home-assistant = {
      enable = true;
      domain = "home.dempster.me";
      matterInterface = "wlp2s0";
      zigbee = {
        adapter = "ember";
        port = "/dev/serial/by-id/usb-Itead_Sonoff_Zigbee_3.0_USB_Dongle_Plus_V2_487d1aa35f12f0119e140714773d9da9-if00-port0";
      };
    };
    ld.enable = true;
    nfs.exports = [ "Projects" ];
    ssh = {
      enable = true;
      passwordAuthentication = true;
    };
    tailscale.enable = true;

    home.custom = {
      claude-code = {
        enable = true;
        extras.enable = true;
      };
      cli.enable = true;
      gh.enable = true;
      git.enable = true;
      go.enable = true;
      herdr.enable = true;
      javascript.enable = true;
      mise.enable = true;
      neovim.enable = true;
      python.enable = true;
      rust.enable = true;
      ssh.enable = true;
    };
  };

  custom.machine = {
    timeZone = "Europe/London";
    defaultLocale = "en_GB";
  };

  boot.loader.systemd-boot.configurationLimit = 5;
}
