{ pkgs }:

{
  packages = with pkgs; [
    deno
    gopls
    lua-language-server
    nil
    rust-analyzer
    svelte-language-server
    typescript
    typescript-language-server
    vim-language-server
  ];
}
