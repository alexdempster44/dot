{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    neo-tree-nvim
  ];
}
