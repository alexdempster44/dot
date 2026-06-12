{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    nvim-web-devicons
  ];
}
