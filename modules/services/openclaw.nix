{ pkgs, inputs, ... }:
let
  secretsDir = "/home/nix/ollama-agent";
  githubLogin = "SourTyJohn";
  githubEmail = "${githubLogin}@users.noreply.github.com";
in
{
  nixpkgs.overlays = [ inputs.nix-openclaw.overlays.default ];

  # python3/stat/readlink are part of the SSH sandbox contract; Brave is the
  # only browser the agent is allowed to launch.
  environment.systemPackages = [ pkgs.brave pkgs.python3 ];

  services.openssh = {
    enable = true;
    openFirewall = false;
    # The sandbox connects to 127.0.0.1 only; do not expose sshd off-host.
    listenAddresses = [
      {
        addr = "127.0.0.1";
        port = 22;
      }
    ];
    settings = {
      PasswordAuthentication = false;
      AllowUsers = [ "ollama" ];
    };
  };

  # Host key for git-over-SSH inside the sandbox (which has no ~/.ssh).
  programs.ssh.knownHosts."github.com".publicKey = "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=";

  # The sandboxed agent runs as `ollama`: let it sign with nix's GitHub key
  # through the agent socket instead of copying the private key.
  programs.ssh.extraConfig = ''
    Match LocalUser ollama
      IdentityAgent /run/openclaw-ssh-agent/agent.sock
  '';

  systemd.services.openclaw-ssh-agent = {
    description = "SSH agent holding the OpenClaw GitHub key";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    environment.SSH_AUTH_SOCK = "/run/openclaw-ssh-agent/agent.sock";
    path = [
      pkgs.coreutils
      pkgs.openssh
    ];
    # ssh-agent forces umask 0177 on the socket, so chmod is still required
    # for the ollama group to reach it.
    script = ''
      set -eu
      sock=/run/openclaw-ssh-agent/agent.sock
      rm -f "$sock"
      ssh-agent -D -a "$sock" &
      agent=$!
      for _ in $(seq 50); do
        [ -S "$sock" ] && break
        sleep 0.1
      done
      chmod 0660 "$sock"
      SSH_AUTH_SOCK="$sock" ssh-add /home/nix/.ssh/openclaw_github
      wait "$agent"
    '';
    serviceConfig = {
      Type = "simple";
      User = "nix";
      Group = "ollama";
      RuntimeDirectory = "openclaw-ssh-agent";
      RuntimeDirectoryMode = "0750";
      UMask = "0007";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  systemd.tmpfiles.rules = [
    "d ${secretsDir} 0700 nix users -"
    # Seed the agent workspace from the repo. `C` copies only when the target is
    # missing, so runtime edits the agent makes to these files survive rebuilds.
    # BOOTSTRAP.md is intentionally absent: it is a one-time ritual the agent
    # deletes, and seeding it would resurrect it on every rebuild.
    "d /var/lib/openclaw 0750 nix users -"
    "d /var/lib/openclaw/workspace 0755 nix users -"
    "C /var/lib/openclaw/workspace/AGENTS.md 0644 nix users - ${./openclaw-workspace/AGENTS.md}"
    "C /var/lib/openclaw/workspace/SOUL.md 0644 nix users - ${./openclaw-workspace/SOUL.md}"
    "C /var/lib/openclaw/workspace/USER.md 0644 nix users - ${./openclaw-workspace/USER.md}"
    "C /var/lib/openclaw/workspace/IDENTITY.md 0644 nix users - ${./openclaw-workspace/IDENTITY.md}"
  ];

  services.openclaw-gateway = {
    enable = true;
    user = "nix";
    group = "users";
    createUser = false;
    stateDir = "/var/lib/openclaw";
    environmentFiles = [ "${secretsDir}/telegram-user-id.env" ];
    environment = {
      GIT_AUTHOR_NAME = githubLogin;
      GIT_AUTHOR_EMAIL = githubEmail;
      GIT_COMMITTER_NAME = githubLogin;
      GIT_COMMITTER_EMAIL = githubEmail;
    };
    config = {
      gateway = {
        mode = "local";
        auth.token = {
          source = "file";
          provider = "filemain";
          id = "value";
        };
      };

      secrets = {
        providers.filemain = {
          source = "file";
          path = "${secretsDir}/gateway-token";
          mode = "singleValue";
        };
        defaults.file = "filemain";
      };

      channels.telegram = {
        enabled = true;
        dmPolicy = "allowlist";
        tokenFile = "${secretsDir}/telegram-bot-token";
        # Resolved from TELEGRAM_USER_ID in ${secretsDir}/telegram-user-id.env.
        allowFrom = [ "\${TELEGRAM_USER_ID}" ];
      };

      models.providers.ollama = {
        api = "ollama";
        baseUrl = "http://127.0.0.1:11434";
        apiKey = "ollama-local";
        models = [
          {
            id = "qwen3:4b";
            name = "qwen3:4b";
            reasoning = false;
            input = [ "text" ];
            cost = {
              input = 0;
              output = 0;
              cacheRead = 0;
              cacheWrite = 0;
            };
            contextWindow = 16384;
            contextTokens = 16384;
            maxTokens = 4096;
            params.num_ctx = 16384;
          }
        ];
      };

      agents.defaults = {
        model.primary = "ollama/qwen3:4b";
        models."ollama/qwen3:4b".params.thinking = false;
        workspace = "/var/lib/openclaw/workspace";
        sandbox = {
          mode = "all";
          backend = "ssh";
          scope = "session";
          workspaceAccess = "rw";
          ssh = {
            target = "ollama@127.0.0.1";
            workspaceRoot = "/data/ollama/openclaw-sandboxes";
            identityFile = "/home/nix/.ssh/openclaw_local";
            knownHostsFile = "/home/nix/.ssh/known_hosts";
          };
        };
      };

      tools.elevated.enabled = false;

      browser = {
        enabled = true;
        defaultProfile = "openclaw";
        executablePath = "/run/current-system/sw/bin/brave";
      };
    };
  };
}
