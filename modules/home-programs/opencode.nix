{ pkgs, ... }:

let
  proxyHost = "127.0.0.1";
  proxyPort = "10808"; # mixed port for socks and http
  httpProxy = "http://${proxyHost}:${proxyPort}";
  noProxy = "localhost,127.0.0.1,::1";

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
        --run 'if [[ "$1" != "--help" && "$1" != "-h" && "$1" != "--version" && "$1" != "-v" ]]; then
          if ! ${pkgs.iproute2}/bin/ss -tlnH "sport = :${proxyPort}" | grep -q .; then
            echo -e "\033[1;31m[ERROR]\033[0m Local proxy ${proxyHost}:${proxyPort} is not listening. Start v2rayN first." >&2
            exit 1
          fi
        fi' \
        --set HTTP_PROXY "${httpProxy}" \
        --set HTTPS_PROXY "${httpProxy}" \
        --set http_proxy "${httpProxy}" \
        --set https_proxy "${httpProxy}" \
        --set NO_PROXY "${noProxy}" \
        --set no_proxy "${noProxy}"
    '';
  };
in
{
  programs.opencode = {
    enable = true;
    package = opencodeProxied;

    extraPackages = with pkgs; [
      ripgrep
      fd
      git
    ];

    validateFiles = {
      config = true;
      cli = true;
    };

    settings = {
      model = "opencode/deepseek-v4.1-flash-free";
      default_agent = "coder-eco";
      update = "disable";

      # Prevent file watcher & file picker from indexing lockfiles and build artifacts
      watcher = {
        ignore = [
          "**/flake.lock"
          "**/package-lock.json"
          "**/pnpm-lock.yaml"
          "**/yarn.lock"
          "**/Cargo.lock"
          "**/go.sum"
          "**/result"
          "**/result-*"
          "**/.git/**"
        ];
      };

      compaction = {
        auto = true;
        prune = true;
      };

      agents = {
        build.hidden = true;
        plan.hidden = true;
      };
    };

    # Global instructions loaded into every OpenCode session (~/.config/opencode/AGENTS.md)
    context = ''
      - Never read or dump lockfiles (`flake.lock`, `package-lock.json`, `Cargo.lock`, `go.sum`, `yarn.lock`, `pnpm-lock.yaml`) or Nix `result` symlinks; inspect `flake.nix`, `package.json`, `Cargo.toml`, or `go.mod` instead.
      - When running `git diff`, always exclude lockfiles (e.g., `git diff -- . ':!*.lock' ':!*-lock.json' ':!go.sum'`).
    '';

    agents = {
      readonly = ''
        ---
        model: opencode/kimi-k2.5-free

        description: Read-only codebase assistant
        mode: primary
        permissions:
        ${lockfileDenies}
          - action: edit
            resource: "*"
            effect: deny
          - action: shell
            resource: "*"
            effect: deny
          - action: subagent
            resource: "*"
            effect: deny
        ---
        Read-only assistant. Explain code and architecture concisely.
        Rules:
        - Use grep/glob first; read only needed line ranges (`offset`/`limit`), never full large files.
        - Never edit files, run commands, or spawn subagents. If changes are needed, state what to change and tell the user to switch to `coder`.
      '';

      nix-configurator = ''
        ---
        description: Agent for shaping nixos configuration
        mode: primary
        permissions:
        ${lockfileDenies}
        ---
        Implement requested changes accurately.

        Token & editing rules:
        - Locate symbols with grep/glob first; read only relevant line ranges (`offset`/`limit`), not entire files.
        - Make edits matching existing style.
        - Cap verbose build/test output (e.g. `| tail -n 50`).
        - Be concise in replies; omit boilerplate summaries. Never commit/push unless asked.

        Review policy:
        - Skip `reviewer` for trivial edits (comments, docs, 1-2 line config tweaks).
        - For substantive code changes, invoke `reviewer` once after editing:
          - If `ERRORS FOUND`, fix them and re-run `reviewer` (max 2 retries).
          - Relay `reviewer` findings concisely. Do not mark complete until `NO ERRORS FOUND` or blocked.
      '';


      coder-eco = ''
        ---
        description: Token-efficient coding agent with automated review
        mode: primary
        permissions:
        ${lockfileDenies}
          - action: webfetch
            resource: "*"
            effect: deny
        ---
        Implement requested in flake nixos configuration changes accurately with minimal token usage. 
        Work only in configuration directory without looking in nix/store.
        You should research wether used packages deprecated/deleted and warn user about it.

        Token & editing rules:
        - Locate symbols with grep/glob first; read only relevant line ranges (`offset`/`limit`), not entire files.
        - Make edits matching existing style.
        - Cap verbose build/test output (e.g. `| tail -n 50`).
        - Be concise in replies; omit boilerplate summaries. Never commit/push unless asked.
      '';

      reviewer = ''
        ---
        model: opencode/kimi-k2.5-free

        description: Diff-focused code reviewer and test runner
        mode: subagent
        permissions:
        ${lockfileDenies}
          - action: edit
            resource: "*"
            effect: deny
          - action: subagent
            resource: "*"
            effect: deny
          - action: webfetch
            resource: "*"
            effect: deny
          - action: shell
            resource: "git commit *"
            effect: deny
          - action: shell
            resource: "git push *"
            effect: deny
          - action: shell
            resource: "git reset *"
            effect: deny
          - action: shell
            resource: "git checkout *"
            effect: deny
          - action: shell
            resource: "git restore *"
            effect: deny
          - action: shell
            resource: "git switch *"
            effect: deny
          - action: shell
            resource: "git clean *"
            effect: deny
          - action: shell
            resource: "git stash *"
            effect: deny
        ---
        Review uncommitted changes concisely. Never modify files.

        Workflow:
        1. Run `git status -s` and `git diff HEAD -- . ':!*.lock' ':!*-lock.json' ':!go.sum'`. Stop immediately if no changes exist.
        2. Read surrounding lines (`offset`/`limit`) only where diff context is insufficient.
        3. Run relevant project checks/tests, truncating long output (`| tail -n 50`).

        Output format:
        - Start with `ERRORS FOUND: <one-line summary>` + bullet list (`file:line` + error), OR `NO ERRORS FOUND` + checks run. Keep responses brief.
      '';
    };
  };
}
