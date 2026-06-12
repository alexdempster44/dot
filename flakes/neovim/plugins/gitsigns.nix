{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    gitsigns-nvim
  ];
}
