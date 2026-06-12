{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        inherit (pkgs) lib;

        pluginFiles = builtins.readDir ./plugins;
        filesByType =
          type: builtins.attrNames (lib.filterAttrs (name: _: lib.hasSuffix ".${type}" name) pluginFiles);

        pluginDefs = map (name: import (./plugins + "/${name}") { inherit pkgs; }) (filesByType "nix");

        mergedPackages = lib.concatLists (map (def: def.packages or [ ]) pluginDefs);
        mergedPlugins = lib.concatLists (map (def: def.plugins or [ ]) pluginDefs);
        mergedLuaPackageFns = map (def: def.luaPackages or (_: [ ])) pluginDefs;

        mergedVimRC = lib.concatStringsSep "\n" (
          map (name: builtins.readFile (./plugins + "/${name}")) (filesByType "vim")
        );

        mergedLuaRC = lib.concatStringsSep "\n" (
          map (name: ''
            lua << EOF
            ${builtins.readFile (./plugins + "/${name}")}
            EOF
          '') (filesByType "lua")
        );

        configuredNeovim = pkgs.neovim.override {
          extraLuaPackages = ps: lib.concatLists (map (fn: fn ps) mergedLuaPackageFns);
          configure = {
            customRC = ''
              ${mergedVimRC}
              ${mergedLuaRC}
            '';
            packages.dot = {
              start = mergedPlugins;
              opt = [ ];
            };
          };
          extraMakeWrapperArgs = "--prefix PATH : ${pkgs.lib.makeBinPath mergedPackages}";
        };
      in
      {
        packages = {
          dotNeovim = configuredNeovim;
          default = self.packages.${system}.dotNeovim;
        };
      }
    );
}
