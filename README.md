# dot

NixOS + Home Manager config for my machines (`lpb`, `lpc`, `server`).

```sh
just switch   # rebuild and activate this host
just update   # update flake inputs
just          # list all recipes
```

Hosts live in `hosts/`, reusable modules in `modules/`, and standalone sub-flakes (fish, neovim) in `flakes/`.

## Secure Boot (`lpc`)

`lpc` dual-boots Windows and keeps Secure Boot on via [Lanzaboote](https://github.com/nix-community/lanzaboote), so the signing keys must exist before the first build:

1. Install with Secure Boot off. In the installer, before `nixos-install`, run `sudo sbctl create-keys` and copy `/var/lib/sbctl` to `/mnt/var/lib/sbctl`.
2. Boot NixOS and check `sudo sbctl verify` shows the boot files as signed.
3. In the firmware, clear the Secure Boot keys (Setup Mode), then run `sudo sbctl enroll-keys --microsoft`. Keep `--microsoft`, or Windows and GPU option ROMs won't load.
4. Turn Secure Boot back on and check `bootctl status`.
