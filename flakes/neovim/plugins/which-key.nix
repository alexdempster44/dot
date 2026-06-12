{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    which-key-nvim
  ];
}
