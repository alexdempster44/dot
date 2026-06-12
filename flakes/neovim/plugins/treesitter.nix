{ pkgs }:

let
  weslGrammar = pkgs.tree-sitter-grammars.tree-sitter-wesl;
  weslPlugin = pkgs.runCommand "nvim-treesitter-wesl" { } ''
    mkdir -p $out/parser $out/queries/wesl
    cp ${weslGrammar}/parser $out/parser/wesl.so
    cp ${weslGrammar}/queries/nvim/*.scm $out/queries/wesl/
  '';
in
{
  plugins = [
    pkgs.vimPlugins.nvim-treesitter.withAllGrammars
    weslPlugin
  ];
}
