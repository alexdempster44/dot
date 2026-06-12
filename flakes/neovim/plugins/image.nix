{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    image-nvim
  ];

  packages = with pkgs; [
    imagemagick
  ];

  luaPackages = ps: [ ps.magick ];
}
