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
      "$schema" = "https://opencode.ai";
      model = "opencode/deepseek-v4.1-flash-free";
      theme = "catppuccin";
      autoupdate = false;
    };
  };
}
