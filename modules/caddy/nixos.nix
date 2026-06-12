{
  config,
  lib,
  me,
  pkgs,
  ...
}:

let
  cfg = config.custom.caddy;

  ca = pkgs.runCommand "caddy-local-ca" { nativeBuildInputs = [ pkgs.openssl ]; } ''
    mkdir $out
    openssl req -x509 -nodes -days 3650 \
      -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
      -keyout $out/root.key -out $out/root.crt \
      -subj "/CN=Caddy Local CA (${config.networking.hostName})" \
      -addext "basicConstraints=critical,CA:TRUE" \
      -addext "keyUsage=critical,keyCertSign,cRLSign" \
      -addext "nameConstraints=critical,permitted;DNS:localhost,excluded;IP:0.0.0.0/0.0.0.0,excluded;IP:::/::"
  '';

  upstream =
    proxy:
    lib.concatStringsSep "\n" (
      [
        "route {"
      ]
      ++ lib.optional proxy.dropCookies "request_header -Cookie"
      ++ [
        "reverse_proxy 127.0.0.1:${toString proxy.upstreamPort}"
        "}"
      ]
    );

  proxyRoute =
    proxy:
    if proxy.path == "/" then
      ''
        handle {
          ${upstream proxy}
        }
      ''
    else
      ''
        redir ${proxy.path} ${proxy.path}/ 308
        handle ${proxy.path}/* {
          ${upstream proxy}
        }
      '';

  usesCloudflare = domain: !lib.hasSuffix ".ts.net" domain;

  defaultCloudflareKey = "CLOUDFLARE_API_TOKEN";

  inZone = domain: zone: domain == zone || lib.hasSuffix ".${zone}" domain;

  cloudflareKey =
    domain:
    let
      zones = lib.filter (inZone domain) (lib.attrNames cfg.cloudflare.keys);
    in
    if zones == [ ] then defaultCloudflareKey else cfg.cloudflare.keys.${lib.head zones};

  cloudflareKeys = lib.unique ([ defaultCloudflareKey ] ++ lib.attrValues cfg.cloudflare.keys);

  exportKey = key: "; and set -q ${key}; and printf \"${key}=%s\\n\" \$${key}";

  cloudflareTls = domain: ''
    tls {
      dns cloudflare {env.${cloudflareKey domain}}
    }
  '';

  secretsFile = "${config.users.users.${me.username}.home}/secrets.fish";
  secretsEnv = "/run/caddy-secrets/dns.env";

  domains = lib.unique (lib.mapAttrsToList (_: proxy: proxy.domain) cfg.proxies);
in
{
  options.custom.caddy = {
    enable = lib.mkEnableOption "a Nix-generated, system-trusted CA for Caddy's tls internal";

    rootCert = lib.mkOption {
      type = lib.types.path;
      default = "${ca}/root.crt";
      readOnly = true;
      description = "Root certificate of the generated CA.";
    };

    cloudflare.enable = lib.mkEnableOption "certificates for domains outside ts.net through Cloudflare DNS, using keys from ~/secrets.fish";

    cloudflare.keys = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        "example.com" = "CLOUDFLARE_API_TOKEN_EXAMPLE";
      };
      description = "Variable in ~/secrets.fish holding the Cloudflare key for each zone. Zones not listed use ${defaultCloudflareKey}.";
    };

    proxies = lib.mkOption {
      default = { };
      description = "HTTPS reverse proxies to loopback services, reachable only over Tailscale.";
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            domain = lib.mkOption {
              type = lib.types.str;
              description = "Hostname to serve. ts.net names use a certificate issued by Tailscale, others use Let's Encrypt through Cloudflare DNS.";
            };

            path = lib.mkOption {
              type = lib.types.strMatching "/[^/]*";
              example = "/git";
              description = "Path prefix to route to the upstream, kept when proxying.";
            };

            upstreamPort = lib.mkOption {
              type = lib.types.port;
              description = "Port on 127.0.0.1 to proxy to.";
            };

            dropCookies = lib.mkEnableOption "dropping the Cookie request header, so the upstream never sees session cookies";
          };
        }
      );
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      security.pki.certificateFiles = [ cfg.rootCert ];

      environment.etc."caddy/local-ca/root.crt".source = cfg.rootCert;
      environment.etc."caddy/local-ca/root.key" = {
        source = "${ca}/root.key";
        mode = "0400";
      };
    })

    (lib.mkIf cfg.cloudflare.enable {
      services.caddy = {
        package = pkgs.caddy.withPlugins {
          plugins = [ "github.com/caddy-dns/cloudflare@v0.2.4" ];
          hash = (lib.importJSON ../../hashes.lock).caddy-plugins;
        };
        environmentFile = secretsEnv;
      };

      systemd.services.caddy-secrets = {
        description = "Export Caddy's Cloudflare keys from ${secretsFile}";
        before = [ "caddy.service" ];
        requiredBy = [ "caddy.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          RuntimeDirectory = "caddy-secrets";
          RuntimeDirectoryMode = "0700";
          UMask = "0077";
        };
        script = ''
          ${pkgs.util-linux}/bin/runuser -u ${me.username} -- ${lib.getExe pkgs.fish} --no-config -c \
            'source ${secretsFile}${lib.concatMapStrings exportKey cloudflareKeys}' \
            > ${secretsEnv}
        '';
      };
    })

    (lib.mkIf (cfg.proxies != { }) {
      assertions = [
        {
          assertion = cfg.cloudflare.enable || !lib.any usesCloudflare domains;
          message = "custom.caddy.proxies outside ts.net need custom.caddy.cloudflare.enable.";
        }
      ];

      services.caddy = {
        enable = true;
        virtualHosts = lib.mapAttrs (domain: proxies: {
          extraConfig =
            lib.optionalString (usesCloudflare domain) (cloudflareTls domain)
            + lib.concatMapStringsSep "\n" proxyRoute proxies;
        }) (lib.groupBy (proxy: proxy.domain) (lib.attrValues cfg.proxies));
      };

      services.tailscale.permitCertUid = config.services.caddy.user;

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
        80
        443
      ];
    })
  ];
}
