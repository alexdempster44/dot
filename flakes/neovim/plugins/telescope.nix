{ pkgs }:

{
  packages = with pkgs; [
    ripgrep
    fd
  ];

  plugins = with pkgs.vimPlugins; [
    telescope-nvim
    telescope-ui-select-nvim
  ];
}
