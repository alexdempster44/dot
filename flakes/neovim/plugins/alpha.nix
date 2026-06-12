{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    alpha-nvim
  ];
}
