{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    catppuccin-nvim
  ];
}
