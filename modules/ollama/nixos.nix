{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.ollama;
in
{
  options.custom.ollama.enable = lib.mkEnableOption "Ollama LLM runtime";

  config = lib.mkIf cfg.enable {
    services.ollama = {
      enable = true;
      package = if config.custom.machine.rocm.enable then pkgs.ollama-rocm else pkgs.ollama;
      environmentVariables = {
        OLLAMA_IGPU_ENABLE = "1";
        OLLAMA_CONTEXT_LENGTH = "16384";
      };
    };
  };
}
