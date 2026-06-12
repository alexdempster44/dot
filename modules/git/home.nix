{
  config,
  lib,
  me,
  osConfig,
  pkgs,
  ...
}:

let
  cfg = config.custom.git;

  gitUser =
    (lib.optionalAttrs (me ? name && me.name != null) {
      inherit (me) name;
    })
    // (lib.optionalAttrs (me ? email && me.email != null) {
      inherit (me) email;
    });

  hasSshKey = me ? sshKey && me.sshKey != null;

  sshSign = pkgs.writeShellApplication {
    name = "git-ssh-sign";
    # With the NixOS module enabled, `op` must come from /run/wrappers (setgid
    # onepassword-cli) or the desktop app refuses the connection.
    runtimeInputs =
      lib.optional (!osConfig.custom.onepassword.enable) pkgs._1password-cli
      ++ (with pkgs; [
        coreutils
        gawk
        git
        gnugrep
        gnused
        jq
        openssh
      ]);
    text = builtins.readFile ./ssh-sign.sh;
  };
in
{
  options.custom.git.enable = lib.mkEnableOption "Git";

  config = lib.mkIf cfg.enable {
    home.packages = lib.optionals hasSshKey (
      [ sshSign ] ++ lib.optional (!osConfig.custom.onepassword.enable) pkgs._1password-cli
    );

    programs.git = {
      enable = true;
      settings = lib.mkMerge [
        {
          init.defaultBranch = "main";
          pull.rebase = true;
        }
        (lib.mkIf (gitUser != { }) { user = gitUser; })
        (lib.mkIf hasSshKey {
          user.signingKey = "key::${me.sshKey}";
          gpg.format = "ssh";
          gpg.ssh.program = lib.getExe sshSign;
          gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
          commit.gpgSign = true;
          tag.gpgSign = true;
          core.sshCommand = "${lib.getExe sshSign} ssh";
        })
      ];
    };
    programs.lazygit.enable = true;

    programs.jujutsu = {
      enable = true;
      settings = {
        ui = {
          color = "auto";
          paginate = "auto";
          pager = "less -FRX";
          default-command = "status";
          show-cryptographic-signatures = true;
        };

        aliases = {
          s = [ "status" ];
          n = [ "new" ];
          e = [ "edit" ];
          d = [ "describe" ];
          l = [
            "log"
            "-r"
            "(present(@) | ancestors(immutable_heads().., 2) | present(trunk())) ~ hidden()"
          ];
        };
      }
      // lib.optionalAttrs hasSshKey {
        signing = {
          behavior = "own";
          backend = "ssh";
          backends.ssh.allowed-signers = "~/.ssh/allowed_signers";
          backends.ssh.program = lib.getExe sshSign;
          key = me.sshKey;
        };
      }
      // lib.optionalAttrs (gitUser != { }) { user = gitUser; };
    };

    programs.fish.shellAliases = lib.mkIf config.custom.fish.enable {
      jjn = "jj --config signing.backend=none";
      jjm = "jj --ignore-immutable";
    };
  };
}
