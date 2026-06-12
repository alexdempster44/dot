{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  cfg = config.custom.firefox;
in
{
  options.custom.firefox.enable = lib.mkEnableOption "Firefox Developer Edition";

  config = lib.mkIf cfg.enable {
    programs.firefox = {
      enable = true;
      package = pkgs.firefox-devedition;
      policies.Certificates.Install = lib.optionals osConfig.custom.caddy.enable [
        "${osConfig.custom.caddy.rootCert}"
      ];
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications = lib.genAttrs [
        "text/html"
        "application/xhtml+xml"
        "application/x-extension-htm"
        "application/x-extension-html"
        "application/x-extension-shtml"
        "application/x-extension-xhtml"
        "application/x-extension-xht"
        "image/svg+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
        "x-scheme-handler/chrome"
      ] (_: "firefox-devedition.desktop");
    };

    xdg.configFile."mimeapps.list".force = true;
    xdg.dataFile."applications/mimeapps.list".force = true;
  };
}
