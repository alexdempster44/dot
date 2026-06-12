{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.tailscale;
  tailscale = lib.getExe config.services.tailscale.package;
  fzf = lib.getExe pkgs.fzf;
in
{
  options.custom.tailscale.enable = lib.mkEnableOption "Tailscale mesh VPN";

  config = lib.mkIf cfg.enable {
    services.tailscale = {
      enable = true;
      extraSetFlags = [ "--accept-dns=true" ];
    };

    services.resolved.enable = true;

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
      3000
      3001
      4173
      5173
      8000
      8080
      8081
    ];

    programs.fish.interactiveShellInit = ''
      function tsmullvad
          set -l nodes (${tailscale} exit-node list 2>/dev/null | grep 'mullvad\.ts\.net')
          if test -z "$nodes"
              echo "No Mullvad exit nodes available." >&2
              return 1
          end

          set -l choice (printf '%s\n' "None (disable exit node)" $nodes \
              | ${fzf} --prompt="Mullvad exit node> " \
                       --header="Select a Mullvad exit node to enable, or None to disable")
          or return 1
          test -z "$choice"; and return 1

          if string match -q "None*" -- "$choice"
              ${tailscale} set --exit-node=
              echo "Exit node disabled."
          else
              set -l host (string match -r '\S+\.mullvad\.ts\.net' -- "$choice")
              ${tailscale} set --exit-node="$host"
              echo "Exit node set to $host."
          end
      end
    '';
  };
}
