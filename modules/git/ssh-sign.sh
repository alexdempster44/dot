runtime="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
session_file="$runtime/op-session"
ref_dir="${XDG_CACHE_HOME:-$HOME/.cache}/git-ssh-sign"
pubkey=""
# Match the shell's `unlock`: token-based sessions, not per-terminal app integration.
export OP_BIOMETRIC_UNLOCK_ENABLED=false

say() { { echo "git-ssh-sign: $*" >/dev/tty; } 2>/dev/null || echo "git-ssh-sign: $*" >&2; }
die() {
  say "$*"
  exit 1
}

op_() {
  local token
  token=$(cat "$session_file" 2>/dev/null || true)
  op ${token:+--session "$token"} "$@"
}

ensure_session() {
  op_ whoami >/dev/null 2>&1 && return
  if ! { : </dev/tty; } 2>/dev/null; then
    die "1Password is locked and there's no terminal to sign in from. Run 'unlock' in a shell first."
  fi
  if [ -z "$(op account list 2>/dev/null)" ]; then
    say "no 1Password account set up for the op CLI yet; adding one"
    op account add </dev/tty >/dev/tty 2>&1 || die "op account add failed"
  fi
  say "1Password is locked; signing in"
  local token
  token=$(op signin --raw </dev/tty 2>/dev/tty) || die "1Password sign-in failed"
  install -m 600 /dev/null "$session_file"
  printf '%s\n' "$token" >"$session_file"
}

find_key_ref() {
  local id vault pk
  while IFS=$'\t' read -r id vault; do
    pk=$(op_ item get "$id" --vault "$vault" --fields "public key" 2>/dev/null | tr -d '"' | awk '{print $1" "$2}')
    if [ "$pk" = "$pubkey" ]; then
      echo "op://$vault/$id/private key?ssh-format=openssh"
      return
    fi
  done < <(op_ item list --categories "SSH Key" --format json | jq -r '.[] | [.id, .vault.id] | @tsv')
  die "no SSH Key item in 1Password matches $pubkey"
}

read_private_key() {
  local cache ref key
  cache="$ref_dir/$(printf '%s' "$pubkey" | sha256sum | cut -c1-16)"
  if ref=$(cat "$cache" 2>/dev/null) && key=$(op_ read "$ref" 2>/dev/null); then
    printf '%s\n' "$key"
    return
  fi
  ref=$(find_key_ref)
  mkdir -p "$ref_dir"
  printf '%s\n' "$ref" >"$cache"
  op_ read "$ref" || die "couldn't read the private key from 1Password"
}

with_key() {
  ensure_session
  local key
  key=$(read_private_key)
  export SSH_AUTH_SOCK="$runtime/git-ssh-sign.$$.sock"
  eval "$(ssh-agent -s -a "$SSH_AUTH_SOCK")" >/dev/null
  trap 'ssh-agent -k >/dev/null 2>&1' EXIT
  printf '%s\n' "$key" | ssh-add -q - || die "couldn't load the key into the signing agent"
  "$@"
}

agent_has_key() {
  ssh-add -L 2>/dev/null | awk '{print $1" "$2}' | grep -qxF "$pubkey"
}

add_to_agent() {
  agent_has_key && return
  ensure_session
  local key
  key=$(read_private_key)
  printf '%s\n' "$key" | ssh-add -q - || die "couldn't load the key into the agent at $SSH_AUTH_SOCK"
}

remove_from_agent() {
  agent_has_key || return 0
  local pubfile
  pubfile=$(mktemp)
  printf '%s\n' "$pubkey" >"$pubfile"
  # Best effort: the 1Password desktop agent holds the key itself and refuses removal.
  ssh-add -q -d "$pubfile" 2>/dev/null || true
  rm -f "$pubfile"
}

configured_key() {
  { git config --get user.signingKey || true; } | sed 's/^key:://' | awk '{print $1" "$2}'
}

if [ "${1:-}" = agent-add ] || [ "${1:-}" = agent-remove ]; then
  pubkey=$(configured_key)
  [ -n "$pubkey" ] || die "no user.signingKey configured"
  if [ "$1" = agent-add ]; then add_to_agent; else remove_from_agent; fi
  exit
fi

if [ "${1:-}" = ssh ]; then
  # Used as git's core.sshCommand: authenticate with the signing key from 1Password.
  shift
  pubkey=$(configured_key)
  [ -n "$pubkey" ] || exec ssh "$@"
  with_key ssh "$@"
  exit
fi

signing=0 keyfile="" prev=""
for arg in "$@"; do
  [ "$prev" = -Y ] && [ "$arg" = sign ] && signing=1
  [ "$prev" = -f ] && keyfile=$arg
  prev=$arg
done
if [ "$signing" -ne 1 ] || [ -z "$keyfile" ] || ! grep -q '^ssh-\|^ecdsa-\|^sk-' "$keyfile" 2>/dev/null; then
  exec ssh-keygen "$@"
fi

pubkey=$(awk '{print $1" "$2; exit}' "$keyfile")
with_key ssh-keygen "$@"
