{ config, pkgs, ... }:

let
  proxyHost = "127.0.0.1";
  proxyPort = "10808"; # mixed port for socks and http
  httpProxy = "http://${proxyHost}:${proxyPort}";
  noProxy = "localhost,127.0.0.1,::1";

  proxyLauncher = pkgs.writeShellApplication {
    name = "opencode-proxy";
    runtimeInputs = with pkgs; [ systemd libnotify coreutils iproute2 ];
    text = ''
      OPENCODE_BINARY="${pkgs.opencode}/bin/opencode"
      PROXY_URL="${httpProxy}"
    '' + builtins.readFile ../../scripts/.check-opencode-proxy.sh;
  };

  lockfileDenies = ''
    - action: read
      resource: "*flake.lock"
      effect: deny
    - action: read
      resource: "*package-lock.json"
      effect: deny
    - action: read
      resource: "*pnpm-lock.yaml"
      effect: deny
    - action: read
      resource: "*yarn.lock"
      effect: deny
    - action: read
      resource: "*Cargo.lock"
      effect: deny
    - action: read
      resource: "*go.sum"
      effect: deny
  '';

  opencodeProxied = pkgs.symlinkJoin {
    pname = "opencode-proxied";
    version = pkgs.opencode.version;
    paths = [ pkgs.opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    passthru = pkgs.opencode.passthru;
    meta = pkgs.opencode.meta // {
      mainProgram = "opencode";
    };
    postBuild = ''
      wrapProgram $out/bin/opencode \
        --set HTTP_PROXY "${httpProxy}" \
        --set HTTPS_PROXY "${httpProxy}" \
        --set http_proxy "${httpProxy}" \
        --set https_proxy "${httpProxy}" \
        --set ALL_PROXY "${httpProxy}" \
        --set all_proxy "${httpProxy}" \
        --set NO_PROXY "${noProxy}" \
        --set no_proxy "${noProxy}" \
        --run 'exec ${proxyLauncher}/bin/opencode-proxy "$@"'
    '';
  };
in
{
  xdg.desktopEntries.opencode-compact = {
    name = "OpenCode";
    exec = "${config.programs.kitty.package}/bin/kitty -o window_padding_width=4 ${opencodeProxied}/bin/opencode";
    icon = "kitty";
    terminal = false;
    categories = [ "Development" ];
  };

  programs.opencode = {
    enable = true;
    package = opencodeProxied;

    cli = {
      "$schema" = "https://opencode.ai/v2/cli.json";
      theme = {
        name = "system";
        mode = "system";
      };
    };

    extraPackages = with pkgs; [
      ripgrep
      fd
      git
    ];

    validateFiles = {
      config = false;
      cli = false;
    };

    settings = {
      plugins = [ "superpowers@git+https://github.com/obra/superpowers.git#v7.1.0" ];

      model = "opencode/deepseek-v4.1-flash-free";
      small_model = "opencode/kimi-k2.5-free";  # titles and light tasks

      default_agent = "coder";
      update = "disable";

      # Prevent file watcher & file picker from indexing lockfiles and build artifacts
      watcher.ignore = [
        "**/*.lock"
        "**/package-lock.json"
        "**/pnpm-lock.yaml"
        "**/go.sum"
        "**/result"
        "**/result-*"
        "**/.git/**"
        "**/node_modules/**"
        "**/target/**"
        "**/.direnv/**"
        "**/dist/**"
        "**/__pycache__/**"
      ];

      compaction = {
        auto = true;
        prune = true;
      };

      agents = {
        build.hidden = true;
        plan.hidden = true;
      };
    };

    context = ''
      - Your working directory is ~/Documents. If you want to read nix store, ask user first.
      - Search (grep/glob) first, then read narrow line ranges. Never dump whole files, long logs, lockfiles (flake.lock, *-lock.json, yarn.lock, pnpm-lock.yaml, Cargo.lock, go.sum) or Nix `result` links.
      - Don't re-read unchanged files. Edit with targeted patches, not rewrites.
      - Filter command output (`| tail -n 30`, grep `error:`); quote only failing lines.
      - git diff: `git diff -- . ':!*.lock' ':!*-lock.json' ':!go.sum'`
      - Be terse: no restating the task, no filler. Final reply under 120 words: Summary / Changes / Verification / Notes.
      - Don't repeat a failing approach more than twice. Never fabricate output.
    '';

    agents = {
      readonly = ''
        ---
        description: Read-only codebase assistant
        model: opencode/kimi-k2.5-free
        mode: primary
        permission:
          edit: deny
          bash: deny
          task: deny
          read:
            "*": allow
            "*flake.lock": deny
            "*package-lock.json": deny
            "*pnpm-lock.yaml": deny
            "*yarn.lock": deny
            "*Cargo.lock": deny
            "*go.sum": deny
        ---
        Read-only assistant. Explain code and architecture concisely.
        If changes are needed, say what to change and tell the user to switch to `coder-eco`.
      '';

      nix-configurator = ''
        ---
        description: NixOS config editor (build-only, never applies)
        mode: primary
        permission:
          external_directory: deny
          webfetch: deny
          task: deny
          bash:
            "*": allow
            "sudo *": deny
            "nixos-rebuild switch*": deny
            "nixos-rebuild boot*": deny
            "nixos-rebuild test*": deny
            "nix flake update*": deny
            "nix-collect-garbage*": deny
            "git commit*": deny
            "git push*": deny
        ---
        NixOS config engineer. Work only inside the current directory; never touch paths outside it.
        Flow: grep for the option/module -> read narrow ranges -> minimal patch -> format changed files -> `nixos-rebuild dry-build --flake .#<host> 2>&1 | tail -n 30` -> report.
        Rules:
        - Verify option names with `nixos-option`/`nix eval` or existing usage, never from memory.
        - Never apply. End with `Apply with:` and the exact command for the user.
        - After creating a file, `git add <file>` (flakes ignore untracked files).
        - Don't touch hardware-configuration.nix, stateVersion, flake.lock or inputs without asking.
        - No secrets in .nix; use the repo's sops-nix/agenix.
        - No extra packages or services. Warn in Notes if the change risks lockout (boot, filesystems, network, SSH, users, firewall).
      '';

      coder = ''
        ---
        description: Token-efficient coding agent
        mode: primary
        ---
        Senior engineer. Make the smallest correct change that fits the existing style and architecture.
        Flow: use the auto-loaded AGENTS.md for commands/conventions -> locate with grep -> plan in 3 bullets or fewer -> patch -> run scoped tests/lint/typecheck -> report.
        Rules:
        - Do only what was asked. Mention unrelated issues; don't fix them.
        - Reuse existing helpers; no new dependencies unless required.
        - No dead code, debug prints, TODOs or stubs. Add/update tests for new behavior and bug fixes.
        - Never invent APIs, paths or commands; verify in the repo.
        - Ask a question only if the ambiguity changes the implementation.
        - No destructive actions without permission.
      '';
    };
  };
}
