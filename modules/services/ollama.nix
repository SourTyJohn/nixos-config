{ pkgs, lib, ... }:
{
  services.ollama = {
    enable = true;
    # The nixpkgs ollama module replaced `acceleration` with the package choice.
    package = lib.mkDefault pkgs.ollama-cuda;
    # Static account: the OpenClaw sandbox logs in as this user over SSH.
    user = "ollama";
    modelsDir = "/data/ollama/models";
    environmentVariables = {
      OLLAMA_KEEP_ALIVE = "15m";
      OLLAMA_MAX_LOADED_MODELS = "1";
    };
    loadModels = [ "qwen3:4b" ];
  };

  users.users.ollama = {
    shell = pkgs.bash;
    # Public half of /home/nix/.ssh/openclaw_local (the gateway's sandbox key).
    openssh.authorizedKeys.keys = [
      ''from="127.0.0.1,::1" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHvoPDwrG97PnSYm7E5oyIHBYqAJQnwBASD++CBg3QWk openclaw-sandbox''
    ];
  };

  systemd.tmpfiles.rules = [
    # Sticky bit: the SSH sandbox rejects world-writable ancestors without it.
    "d /data 1777 root root -"
    "d /data/ollama 0750 ollama ollama -"
    "d /data/ollama/models 0750 ollama ollama -"
    "d /data/ollama/openclaw-sandboxes 0750 ollama ollama -"
  ];
}
