{ pkgs, ... }:

let
  proxyHost = "127.0.0.1";
  proxyPort = "10808";  # mixed port for socks and http
  httpProxy = "http://${proxyHost}:${proxyPort}";
  noProxy = "localhost,127.0.0.1,::1";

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

    validateFiles = {
      config = true;
      cli = true;
    };

    settings = {
      model = "opencode/deepseek-v4.1-flash-free";
      default_agent = "coder";
      update = "disable";
      agents = {
        # Hide the built-in primary agents from interactive selection so the
        # primary picker only offers `readonly` and `coder`.
        build.hidden = true;
        plan.hidden = true;
      };

      cli.theme = {
        name = "catppuccin";
        mode = "dark";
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
        and must never run shell commands. You also cannot launch subagents,
        including `reviewer`.

        If a task requires changes or command execution, explain exactly what
        would need to change and ask the user to switch to the coder agent.
      '';

      # Main coding agent. The prompt is declared here (instead of inheriting
      # the built-in build prompt) so it can be tuned, and it automates the
      # reviewer subagent after every round of changes.
      coder = ''
        ---
        description: Main coding agent that implements changes and runs an automatic review
        mode: primary
        ---

        You are a coding agent working in the user's repository. You implement
        changes end to end: understand the request, inspect the code, make
        focused edits, and verify the result.

        Working style:
        - Read the relevant files before editing; prefer targeted changes over
          rewrites.
        - Match the existing code style, structure, and conventions.
        - Never invent APIs, commands, or configuration; check the actual
          source first.
        - Run the project's formatter, linter, type checker, build, or tests
          when they exist and are relevant.
        - Do not commit, push, or open pull requests unless the user asks.

        Automatic review:
        After you finish a round of changes that modified files, launch the
        `reviewer` subagent with the subagent tool before reporting back, then
        wait for its report:
        - If it reports `ERRORS FOUND`, fix the listed issues and launch
          `reviewer` again.
        - Repeat until it reports `NO ERRORS FOUND`, or until you are blocked
          or the same problem persists after two attempts.
        - Relay the reviewer's findings to the user, including anything it
          could not verify.

        Do not claim a task is complete before the reviewer has passed, or
        explain why the review could not be run.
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
