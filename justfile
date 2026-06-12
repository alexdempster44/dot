import? "my.justfile"

host := env("HOST", `hostname | sed 's/^[^-]*-//'`)
flake := "path:.#" + host

[private]
default:
    @just --list --unsorted

alias s := switch
# Rebuild and activate
[group('rebuild')]
switch:
    nixos-rebuild switch --sudo --flake {{ flake }}

# Rebuild, activate on next boot
[group('rebuild')]
boot:
    nixos-rebuild boot --sudo --flake {{ flake }}

alias t := test
# Rebuild, activate until reboot
[group('rebuild')]
test:
    nixos-rebuild test --sudo --flake {{ flake }}

alias b := build
# Build without activating
[group('rebuild')]
build:
    nixos-rebuild build --flake {{ flake }}

alias v := vm
# Build and run in a VM
[group('vm')]
vm:
    nixos-rebuild build-vm --flake {{ flake }}
    ./result/bin/run-*-vm

# Build a live ISO
[group('vm')]
iso:
    nix build path:.#iso-{{ host }}

# Write this machine's hardware.nix
[group('bootstrap')]
hardware:
    sudo nixos-generate-config --show-hardware-config > hosts/{{ host }}/hardware.nix

alias u := update
# Update all flakes, or only the named sub-flakes and inputs
[group('maintenance')]
update *names:
    ./scripts/update.sh {{ names }}

alias w := wallpapers
# Render wallpapers on the GPU for this host's monitor into modules/wallpapers/videos; commit the result
[group('maintenance')]
wallpapers count="3":
    #!/usr/bin/env bash
    set -euo pipefail
    user=$(nix eval --raw --file me.nix username)
    option="path:.#nixosConfigurations.{{ host }}.config.home-manager.users.$user.custom.wallpapers"
    width=$(nix eval --raw "$option.width" --apply toString)
    height=$(nix eval --raw "$option.height" --apply toString)
    render=$(nix build --no-link --print-out-paths path:.#wallpaper-render)/bin/wallpaper-render
    out=modules/wallpapers/videos/${width}x${height}
    rm -rf "$out" && mkdir -p "$out"
    for style in $("$render" --list); do
        for seed in $(seq 1 {{ count }}); do
            "$render" "$style" "$seed" "$out/$style-$seed.mp4" --width "$width" --height "$height"
        done
    done

alias f := fmt
# Format Nix files and this justfile
[group('maintenance')]
fmt:
    nix fmt
    just --fmt

alias l := lint
# Lint Nix files
[group('maintenance')]
lint:
    nix shell --inputs-from path:. nixpkgs#statix nixpkgs#deadnix -c sh -c 'statix check . && deadnix --fail --no-lambda-pattern-names --no-lambda-arg .'

alias c := check
# Evaluate the flake
[group('maintenance')]
check:
    nix flake check path:.

# Collect garbage, optimise store
[group('maintenance')]
gc:
    sudo nix-collect-garbage --delete-older-than 7d
    nix-collect-garbage --delete-older-than 7d
    nix store optimise
