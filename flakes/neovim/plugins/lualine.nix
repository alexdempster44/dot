{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    lualine-nvim
  ];
}
