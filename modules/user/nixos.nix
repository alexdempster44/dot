{
  config,
  lib,
  pkgs,
  inputs,
  me,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  options.custom.home = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
    description = "Home-manager configuration for ${me.username} on this machine";
  };

  config = {
    users.users.${me.username} = {
      isNormalUser = true;
      description = me.username;
      initialPassword = "password";
      extraGroups = [
        "wheel"
        "networkmanager"
        "video"
        "audio"
        "dialout"
      ];
      shell = lib.mkDefault pkgs.bash;
    };

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      extraSpecialArgs = { inherit inputs me; };
      users.${me.username} = {
        imports = (import ../.).home ++ [ config.custom.home ];
        home.stateVersion = "26.11";
      };
    };
  };
}
