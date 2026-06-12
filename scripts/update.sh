#!/usr/bin/env bash
# Update all flakes, or only the named sub-flakes and inputs
set -euo pipefail

cd "$(dirname "$0")/.."

if [ "$#" -eq 0 ]; then
  for flake in flakes/*; do nix flake update --flake "path:./$flake"; done
  nix flake update
else
  inputs=()
  for name in "$@"; do
    if [ -d "flakes/$name" ]; then
      nix flake update --flake "path:./flakes/$name"
      inputs+=("dot${name^}")
    else
      inputs+=("$name")
    fi
  done
  nix flake update "${inputs[@]}"
fi

lock_hash() {
  local output hash
  if output=$(nix build --no-link "path:.#nixosConfigurations.server.config.$2" 2>&1); then
    return
  fi
  hash=$(sed -n 's/^ *got: *//p' <<< "$output" | head -1)
  if [ -z "$hash" ]; then
    echo "$output" >&2
    exit 1
  fi
  jq --arg key "$1" --arg hash "$hash" '.[$key] = $hash' hashes.lock > hashes.lock.tmp
  mv hashes.lock.tmp hashes.lock
  echo "Updated $1 in hashes.lock"
}

lock_hash caddy-plugins services.caddy.package.src
