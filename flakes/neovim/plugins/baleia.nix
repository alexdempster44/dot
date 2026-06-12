{ pkgs }:

{
  plugins = with pkgs.vimPlugins; [
    baleia-nvim
  ];
}
