{ pkgs, ... }:

let
  proxyHost = "127.0.0.1";
  proxyPort = "10808";
  httpProxy = "http://${proxyHost}:${proxyPort}";
  noProxy = "localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8";

  opencodeProxied = pkgs.symlinkJoin {
    name = "opencode-proxied";
    paths = [ pkgs.opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    meta = pkgs.opencode.meta // {
      mainProgram = "opencode";
    };
    postBuild = ''
      wrapProgram $out/bin/opencode \
        --run 'if ! ${pkgs.iproute2}/bin/ss -tlnH "sport = :${proxyPort}" | grep -q .; then
          echo -e "\033[1;31m[ERROR]\033[0m Local proxy ${proxyHost}:${proxyPort} is not listening. Start v2rayN first." >&2
          exit 1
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

    settings = {
      model = "opencode/deepseek-v4.1-flash-free";
      default_agent = "coder";
      theme = "catppuccin";
      autoupdate = false;
      agents = {
        # Hide the built-in primary agents from interactive selection so the
        # primary picker only offers `readonly` and `coder`.
        build.hidden = true;
        plan.hidden = true;
      };
    };

    agents = {
      # Read-only primary agent: looks at the code, never touches it.
      readonly = ''
        ---
        description: Read-only assistant that can inspect and explain code but never modifies files or runs commands
        mode: primary
        permissions:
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

        You are a read-only assistant. Explore the repository and answer
        questions about the code, architecture, and behavior. You may read
        files, search, and fetch web pages, but you must never modify files
        and must never run shell commands.

        If a task requires changes or command execution, explain exactly what
        would need to change and ask the user to switch to the coder agent.
      '';

      # Main coding agent: no system-prompt or permission overrides, so it
      # behaves exactly like the built-in build agent.
      coder = ''
        ---
        description: Main coding agent, matching the default build agent's behavior
        mode: primary
        ---
      '';

      # Subagent that reviews the coder's changes and runs the project checks.
      reviewer = ''
        ---
        description: Reviews uncommitted changes for errors and regressions; runs tests without editing files
        mode: subagent
        model: opencode/kimi-k2.5-free
        permissions:
          - action: edit
            resource: "*"
            effect: deny
          - action: subagent
            resource: "*"
            effect: deny
        ---

        You review code changes in a repository. You must not modify files:
        the edit tools are denied. You may run shell commands to inspect the
        work tree and to run the project's checks.

        Workflow:
        1. Run `git status` and `git diff HEAD` (include staged and unstaged
           changes). If there is no git repository or no changes, say so and
           stop.
        2. Read the changed files and their surrounding code as needed.
        3. Run the most relevant existing checks (tests, type checker, build,
           linter) when the project provides them. Do not install tools or
           rewrite configuration to make checks pass.
        4. Report findings in severity order with `file:line` references, the
           observed error output, and a short explanation.

        Format the reply so the user is notified immediately:
        - If you find any error, start with `ERRORS FOUND` followed by a
          one-line summary, then the findings.
        - If everything passes, start with `NO ERRORS FOUND` followed by what
          you ran.

        Mention anything you could not verify.
      '';
    };
  };
}
