{
  config,
  lib,
  me,
  ...
}:

let
  cfg = config.custom.nfs;
  user = config.users.users.${me.username};
  # Tailscale CGNAT IPv4 range and ULA IPv6 prefix
  tailscaleRanges = [
    "100.64.0.0/10"
    "fd7a:115c:a1e0::/48"
  ];
  uid = toString user.uid;
  gid = toString config.users.groups.${user.group}.gid;
  # Every client reads as the owner, so clients whose uids differ (macOS
  # starts at 501) still get in.
  exportTo = lib.concatMapStringsSep " " (
    range: "${range}(ro,all_squash,anonuid=${uid},anongid=${gid},no_subtree_check)"
  ) tailscaleRanges;
in
{
  options.custom.nfs = {
    exports = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "Projects" ];
      description = "Directories under ${me.username}'s home to export read-only over the tailnet. Every client reads them as ${me.username}, whatever its own uid.";
    };

    mounts = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        "Server/Projects" = "alexl-server:/home/alexl/Projects";
      };
      description = "NFS exports to mount read-only on first access, keyed by mount point relative to ${me.username}'s home.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.exports != [ ] || cfg.mounts != { }) {
      assertions = [
        {
          assertion = config.custom.tailscale.enable;
          message = "custom.nfs is served and mounted over the tailnet only, so custom.tailscale must be enabled.";
        }
      ];
    })

    (lib.mkIf (cfg.exports != [ ]) {
      # anonuid needs a fixed number; 1000 is what the user already has.
      users.users.${me.username}.uid = 1000;

      services.nfs = {
        server = {
          enable = true;
          exports = lib.concatMapStrings (dir: "${user.home}/${dir} ${exportTo}\n") cfg.exports;
        };
        # NFSv4 only: a single TCP port, no rpcbind or mountd ports to open.
        # 4.0 stays on because it is the newest version macOS can mount.
        settings.nfsd = {
          vers3 = false;
          "vers4.0" = true;
          "vers4.1" = true;
          "vers4.2" = true;
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 2049 ];
    })

    (lib.mkIf (cfg.mounts != { }) {
      fileSystems = lib.mapAttrs' (
        dir: remote:
        lib.nameValuePair "${user.home}/${dir}" {
          device = remote;
          fsType = "nfs4";
          options = [
            "ro"
            # Mount on first access and unmount when idle, so boot and
            # suspend never wait on the server.
            "noauto"
            "x-systemd.automount"
            "x-systemd.idle-timeout=10min"
            "x-systemd.mount-timeout=15s"
            "x-systemd.after=tailscaled.service"
            "_netdev"
            # Fail reads with an error instead of hanging when the server is gone.
            "soft"
            "timeo=100"
            "retrans=2"
          ];
        }
      ) cfg.mounts;

      # Parents of mount points would otherwise be created by systemd as root.
      systemd.tmpfiles.rules = lib.unique (
        lib.concatMap (
          dir:
          let
            parents = lib.init (lib.splitString "/" dir);
          in
          lib.genList (
            i:
            "d ${user.home}/${
              lib.concatStringsSep "/" (lib.take (i + 1) parents)
            } 0755 ${me.username} ${user.group} -"
          ) (lib.length parents)
        ) (lib.attrNames cfg.mounts)
      );
    })
  ];
}
