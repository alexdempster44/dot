let
  features = builtins.attrNames (builtins.readDir ./.);
  modulesNamed =
    file: builtins.filter builtins.pathExists (map (feature: ./${feature}/${file}) features);
in
{
  nixos = modulesNamed "nixos.nix";
  home = modulesNamed "home.nix";
}
