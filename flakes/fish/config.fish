fish_add_path --global --append --path @toolPaths@

status is-interactive; or return

set -g fish_greeting

set -gx STARSHIP_CONFIG @starshipConfig@
source @integrations@/starship.fish
source @integrations@/zoxide.fish
source @integrations@/fzf.fish

alias ls eza
alias ll 'eza -l --icons --git --group-directories-first'
alias la 'eza -la --icons --git --group-directories-first'
alias lla 'eza -la'
alias lt 'eza --tree'
alias j just
alias p proj

function doc -d "cd to ~/Documents, or ~/Documents/<dir> if given"
    cd "$HOME/Documents/$argv[1]"
end

function down -d "cd to ~/Downloads, or ~/Downloads/<dir> if given"
    cd "$HOME/Downloads/$argv[1]"
end

function proj -d "cd to ~/Projects, or ~/Projects/<dir> if given"
    cd "$HOME/Projects/$argv[1]"
end

function ns -d "nix shell a nixpkgs package (unfree allowed); extra args passed after --"
    env NIXPKGS_ALLOW_UNFREE=1 nix shell --impure "nixpkgs#$argv[1]" -- $argv[2..]
end

function nr -d "nix run a nixpkgs-unstable package (unfree allowed); extra args passed after --"
    env NIXPKGS_ALLOW_UNFREE=1 nix run --impure "github:NixOS/nixpkgs/nixos-unstable#$argv[1]" -- $argv[2..]
end

set -g op_session_file "$XDG_RUNTIME_DIR/op-session"
# With desktop app integration, op authorizes each terminal separately and
# `op signin --raw` prints no token, so the session can't be shared. Use
# password sign-in everywhere so one `unlock` covers every shell.
set -gx OP_BIOMETRIC_UNLOCK_ENABLED false

function op -w op
    set -l session
    test -s $op_session_file; and set session --session (cat $op_session_file)
    command op $session $argv
end

function unlock -d "Sign in to 1Password for every shell and load the SSH key into the agent"
    set -l token (command op signin --raw); or return
    if test -z "$token"
        echo "unlock: op signin returned no session token" >&2
        return 1
    end
    install -m 600 /dev/null $op_session_file
    printf '%s\n' $token >$op_session_file
    command -q git-ssh-sign; and git-ssh-sign agent-add
end

function lock -d "Sign out of 1Password in every shell and unload the SSH key"
    command -q git-ssh-sign; and git-ssh-sign agent-remove
    op signout 2>/dev/null
    rm -f $op_session_file
end

set -l fish_secrets "$HOME/secrets.fish"
if not test -e "$fish_secrets"
    printf '%s\n' '# Sourced by fish; put machine-local exports and secrets here.' >"$fish_secrets"
end
source "$fish_secrets"
