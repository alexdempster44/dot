{
  config,
  lib,
  ...
}:

let
  cfg = config.custom.tmux;
in
{
  options.custom.tmux.enable = lib.mkEnableOption "tmux";

  config = lib.mkIf cfg.enable {
    programs.fish.functions = lib.mkIf config.custom.fish.enable {
      tm = {
        description = "Attach to (or create) tmux session <name>; list sessions if no name given";
        body = ''
          if test (count $argv) -eq 0
            tmux ls
            return
          end
          tmux new -A -s $argv[1]
        '';
      };
    };

    programs.tmux = {
      enable = true;

      baseIndex = 1;
      escapeTime = 10;
      focusEvents = true;
      historyLimit = 50000;
      keyMode = "vi";
      mouse = true;
      terminal = "tmux-256color";
      secureSocket = false;

      extraConfig = ''
        # Renumber windows when one is closed
        set -g renumber-windows on

        # True colour support
        set -as terminal-features ",xterm-ghostty:RGB"

        # Extended keys (Kitty keyboard protocol)
        set -s extended-keys always
        set -as terminal-features ",xterm-ghostty:extkeys"

        # Allow programs to pass escape sequences through to the outer terminal
        set -g allow-passthrough on

        # Split panes with | and -, keeping the current path
        bind | split-window -h -c "#{pane_current_path}"
        bind - split-window -v -c "#{pane_current_path}"

        # Switch windows with Ctrl+<digit>, no prefix
        bind -n C-1 select-window -t 1
        bind -n C-2 select-window -t 2
        bind -n C-3 select-window -t 3
        bind -n C-4 select-window -t 4
        bind -n C-5 select-window -t 5
        bind -n C-6 select-window -t 6
        bind -n C-7 select-window -t 7
        bind -n C-8 select-window -t 8
        bind -n C-9 select-window -t 9

        # Vi-style pane navigation
        bind h select-pane -L
        bind j select-pane -D
        bind k select-pane -U
        bind l select-pane -R

        # Reload config
        bind r source-file ~/.config/tmux/tmux.conf \; display "Config reloaded"

        # Pane borders
        set -g pane-border-style "fg=#313244"
        set -g pane-active-border-style "fg=#cba6f7"

        # Messages / command prompt
        set -g message-style "fg=#cdd6f4,bg=#313244"
        set -g message-command-style "fg=#cdd6f4,bg=#313244"

        # Copy-mode selection
        set -g mode-style "fg=#1e1e2e,bg=#cba6f7"

        # Status bar
        set -g status on
        set -g status-position top
        set -g status-justify left
        set -g status-interval 5
        set -g status-style "fg=#cdd6f4,bg=#1e1e2e"

        # Left: session name in a mauve pill
        set -g status-left-length 40
        set -g status-left "#[fg=#1e1e2e,bg=#cba6f7,bold] #S #[fg=#cba6f7,bg=#1e1e2e] "

        # Right: date + time
        set -g status-right-length 60
        set -g status-right "#[fg=#45475a]#[fg=#a6adc8,bg=#45475a] %Y-%m-%d #[fg=#cba6f7,bg=#45475a]#[fg=#1e1e2e,bg=#cba6f7,bold] %H:%M "

        # Inactive windows
        set -g window-status-format "#[fg=#a6adc8,bg=#1e1e2e] #I #W "
        set -g window-status-separator ""

        # Active window
        set -g window-status-current-format "#[fg=#1e1e2e,bg=#89b4fa,bold] #I #W "

        # Activity / bell
        set -g window-status-activity-style "fg=#fab387,bg=#1e1e2e"
        set -g window-status-bell-style "fg=#f38ba8,bg=#1e1e2e,bold"

        # Clock mode (prefix + t)
        set -g clock-mode-colour "#cba6f7"
        set -g clock-mode-style 24
      '';
    };
  };
}
