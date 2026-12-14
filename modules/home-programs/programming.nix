{
  config,
  pkgs,
  ...
}:
let
  vscodeUserSettings = {
    #  if your have it installed
    "workbench.iconTheme" = "material-icon-theme";
    "workbench.colorTheme" = "Dark Modern";

    "editor.letterSpacing" = 0.1;
    "editor.fontSize" = 15;
    "terminal.integrated.gpuAcceleration" = "on";
    "gitlens.hovers.annotations.details" = false;
    "explorer.fileNesting.expand" = false;
    "explorer.compactFolders" = false;
    "explorer.autoReveal" = false;

    "python.analysis.typeCheckingMode" = "standard";
    "ruff.enable" = true;
    "ruff.lineLength" = 79;
    "ruff.lint.enable" = true;
    "[python]" = {
      "editor.formatOnSave" = true;
      "editor.defaultFormatter" = "charliermarsh.ruff";
      "editor.codeActionsOnSave" = {
          "source.fixAll" = "explicit";
      };
    };

    "files.exclude" = {
        "/.git" = true;
        "pycache" = true;
        "**/__pycache__" = true;
        "typings" = false;
        ".idea" = true;
        "common" = false;
    };
  };

  # VS Code must talk to the network directly: launching it from a shell with
  # `proxy_on` exports http_proxy/https_proxy, and Chromium picks up the KDE
  # system proxy (127.0.0.1:10808) set by v2rayN. Unset the env vars and force
  # Chromium's `--no-proxy-server` switch instead.
  vscodeNoProxy = pkgs.symlinkJoin {
    pname = "vscode";
    version = pkgs.vscode.version;
    paths = [ pkgs.vscode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    passthru = pkgs.vscode.passthru;
    meta = pkgs.vscode.meta // {
      mainProgram = "code";
    };
    postBuild = ''
      wrapProgram $out/bin/code \
        --unset http_proxy --unset https_proxy --unset all_proxy --unset ftp_proxy \
        --unset HTTP_PROXY --unset HTTPS_PROXY --unset ALL_PROXY --unset FTP_PROXY \
        --unset no_proxy --unset NO_PROXY \
        --add-flags --no-proxy-server
    '';
  };
in
{
  config = {
    # Packages for programming
    home.packages = with pkgs; [
      # python
      python3
      # python312

      # web-development
      docker
      putty
      redis

      # php
      php

      # do not remove
      git

      # java
      jdk
      spring-boot-cli
    ];

    programs = {
      # Install and configure vscode
      vscode = {
        enable = true;
        package = vscodeNoProxy;

        profiles = {
          default = {
            extensions = with pkgs.vscode-extensions; [
              # nix lang support
              jnoortheen.nix-ide
              arrterian.nix-env-selector
              # python
              ms-python.python
              ms-python.vscode-pylance
              charliermarsh.ruff
              # html
              ecmel.vscode-html-css
              # general
              ms-azuretools.vscode-docker
              mhutchie.git-graph
              github.vscode-github-actions
              # theme
              pkief.material-icon-theme
            ];
            userSettings = vscodeUserSettings;
          };

          golang = {
            extensions = with pkgs.vscode-extensions; [
              # golang
              golang.go
              # html
              ecmel.vscode-html-css
              # general
              ms-azuretools.vscode-docker
              mhutchie.git-graph
              github.vscode-github-actions
            ];
            userSettings = vscodeUserSettings;
          };
        };
      };
        # Git
      git = {
        enable = true;
        settings.user = {
          name = "SourTyJohn";
          email = "mr.ukhov@list.ru";
        };
      };
    };
  };
}
