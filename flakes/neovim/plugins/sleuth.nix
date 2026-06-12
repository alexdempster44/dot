{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    vim-sleuth
  ];
}
