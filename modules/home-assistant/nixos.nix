{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.home-assistant;
  zigbee = cfg.zigbee;

  haPort = 8123;
  z2mPort = 8099;
  matterPort = 5580;
  mqttPort = 1883;

  z2mDir = config.services.zigbee2mqtt.dataDir;
in
{
  options.custom.home-assistant = {
    enable = lib.mkEnableOption "Home Assistant with Matter and Zigbee (zigbee2mqtt)";

    domain = lib.mkOption {
      type = lib.types.str;
      example = "home.example.com";
      description = "Hostname Home Assistant is served on, over Tailscale.";
    };

    matterInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "wlp2s0";
      description = "Network interface the Matter devices are on. Matter devices are found at link-local addresses, which are only meaningful per interface, so with several interfaces (Docker, Tailscale) the server can pick the wrong one and fail to commission.";
    };

    zigbee = {
      port = lib.mkOption {
        type = lib.types.str;
        default = "/dev/ttyACM0";
        example = "/dev/serial/by-id/usb-ITEAD_SONOFF_Zigbee_3.0_USB_Dongle_Plus_V2-if00";
        description = "Serial port of the Zigbee dongle. Prefer a /dev/serial/by-id path, which survives replugging.";
      };

      adapter = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.enum [
            "zstack"
            "ember"
            "deconz"
            "zigate"
          ]
        );
        default = null;
        description = "Adapter driver, or null for zigbee2mqtt to detect it. zstack is TI CC26xx/CC2652 (Sonoff -P), ember is Silicon Labs EFR32 (Sonoff -E).";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    custom.caddy.proxies.home-assistant = {
      inherit (cfg) domain;
      path = "/";
      upstreamPort = haPort;
    };

    services.home-assistant = {
      enable = true;
      extraComponents = [
        "default_config"
        "matter"
        "mqtt"
      ];
      config = {
        default_config = { };
        homeassistant = {
          name = "Home";
          time_zone = config.custom.machine.timeZone;
        };
        http = {
          server_host = [
            "127.0.0.1"
            "::1"
          ];
          server_port = haPort;
          use_x_forwarded_for = true;
          trusted_proxies = [
            "127.0.0.1"
            "::1"
          ];
        };

        # Automations are made in the UI, which saves them to automations.yaml.
        "automation ui" = "!include automations.yaml";
      };
    };

    systemd.tmpfiles.rules = [
      "f ${config.services.home-assistant.configDir}/automations.yaml 0644 hass hass"
    ];

    services.matter-server = {
      enable = true;
      # The server downloads the Matter PAA certificates on every start, and a
      # certificate in that list that the bundled cryptography rejects aborts
      # startup, leaving nothing listening. Skip unparsable ones instead.
      package = pkgs.python-matter-server.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./matter-skip-unparsable-certificate.patch ];
      });
      port = matterPort;
      extraArgs = {
        listen-address = "127.0.0.1";
      }
      // lib.optionalAttrs (cfg.matterInterface != null) { primary-interface = cfg.matterInterface; };
    };

    services.mosquitto = {
      enable = true;
      listeners = [
        {
          address = "127.0.0.1";
          port = mqttPort;
          omitPasswordAuth = true;
          settings.allow_anonymous = true;
          acl = [ "topic readwrite #" ];
        }
      ];
    };

    services.zigbee2mqtt = {
      enable = true;
      settings = {
        homeassistant = {
          enabled = true;
          # Adds event entities for the switch buttons, selectable as triggers.
          experimental_event_entities = true;
        };
        mqtt.server = "mqtt://127.0.0.1:${toString mqttPort}";
        serial = {
          port = zigbee.port;
        }
        // lib.optionalAttrs (zigbee.adapter != null) { inherit (zigbee) adapter; };
        # Not proxied: the UI has no login, so it is only reachable from the
        # server itself, e.g. ssh -L ${toString z2mPort}:127.0.0.1:${toString z2mPort} server.
        frontend = {
          host = "127.0.0.1";
          port = z2mPort;
        };
        advanced = {
          network_key = "!secret network_key";
          # Not secret (both are broadcast), but they must stay fixed.
          pan_id = 32037;
          ext_pan_id = [
            22
            132
            164
            180
            87
            2
            84
            16
          ];
        };
      };
    };

    # The network keys must survive restarts, as changing them drops every
    # paired device, and configuration.yaml is rewritten on each start. So
    # the network key is generated once into secret.yaml, which zigbee2mqtt reads.
    systemd.services.zigbee2mqtt-secrets = {
      description = "Generate zigbee2mqtt network keys";
      before = [ "zigbee2mqtt.service" ];
      requiredBy = [ "zigbee2mqtt.service" ];
      path = [
        pkgs.coreutils
        pkgs.findutils
      ];
      unitConfig.ConditionPathExists = "!${z2mDir}/secret.yaml";
      serviceConfig = {
        Type = "oneshot";
        User = "zigbee2mqtt";
        Group = "zigbee2mqtt";
        UMask = "0077";
        StateDirectory = "zigbee2mqtt";
        StateDirectoryMode = "0700";
      };
      script = ''
        bytes() { od -An -N"$1" -tu1 /dev/urandom | xargs | tr ' ' ','; }
        cat > ${z2mDir}/secret.yaml <<EOF
        network_key: [$(bytes 16)]
        EOF
      '';
    };
    systemd.services.zigbee2mqtt.after = [ "mosquitto.service" ];

    # Matter devices announce themselves over mDNS.
    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
