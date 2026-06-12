{
  inputs = {
    dank-greeter = {
      url = "github:duxlabs-dev/dux-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dms = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dms-claudecode = {
      url = "github:titeya/dms-claudecode";
      flake = false;
    };

    dms-docker-manager = {
      url = "github:LuckShiba/DmsDockerManager";
      flake = false;
    };

    dotFish = {
      url = "path:./flakes/fish";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dotNeovim = {
      url = "path:./flakes/neovim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      inherit (nixpkgs) lib;
      me = import ./me.nix;

      hosts = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts));

      mkHost =
        name:
        lib.nixosSystem {
          specialArgs = { inherit inputs me; };
          modules = [
            ./hosts/${name}
            { networking.hostName = "${me.username}-${name}"; }
          ]
          ++ (import ./modules).nixos
          ++ lib.optional (builtins.pathExists ./hosts/${name}/hardware.nix) ./hosts/${name}/hardware.nix;
        };
    in
    {
      nixosConfigurations = lib.genAttrs hosts mkHost;

      packages.${system} = {
        wallpaper-render =
          nixpkgs.legacyPackages.${system}.callPackage ./modules/wallpapers/render/package.nix
            { };
      }
      // lib.mapAttrs' (
        name: host:
        lib.nameValuePair "iso-${name}"
          (host.extendModules { modules = [ ./modules/iso.nix ]; }).config.system.build.isoImage
      ) self.nixosConfigurations;

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
    };
}
