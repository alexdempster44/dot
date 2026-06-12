{
  lib,
  fish,
  eza,
  fzf,
  starship,
  zoxide,
  runCommand,
  replaceVars,
  symlinkJoin,
  makeBinaryWrapper,
}:

let
  tools = [
    eza
    fzf
    starship
    zoxide
  ];

  integrations = runCommand "dot-fish-integrations" { } ''
    export HOME="$TMPDIR"
    mkdir $out
    ${lib.getExe starship} init fish --print-full-init > $out/starship.fish
    ${lib.getExe zoxide} init fish > $out/zoxide.fish
    ${lib.getExe fzf} --fish > $out/fzf.fish
  '';

  config = replaceVars ./config.fish {
    inherit integrations;
    starshipConfig = ./starship.toml;
    toolPaths = lib.concatMapStringsSep " " (tool: "${lib.getBin tool}/bin") tools;
  };
in
symlinkJoin {
  name = "dot-fish-${fish.version}";
  paths = [ fish ];
  nativeBuildInputs = [ makeBinaryWrapper ];

  postBuild = ''
    rm $out/bin/fish
    makeBinaryWrapper ${lib.getExe fish} $out/bin/fish \
      --inherit-argv0 \
      --add-flag "--init-command=source ${config}"
  '';

  passthru.shellPath = "/bin/fish";
  meta.mainProgram = "fish";
}
