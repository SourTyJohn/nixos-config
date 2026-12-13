{ config, lib, pkgs, ... }:
{
  config.programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    history.size = 10000;

    shellAliases = {
      ll = "ls -l";
      update = "sudo nixos-rebuild switch";
      python-shell = "nix develop ~/Documents/nix-config/nixos#default";
      go-shell = "nix develop ~/Documents/nix-config/nixos#golang";

      proxy_on = ''export HTTP_PROXY="socks5h://127.0.0.1:10808" HTTPS_PROXY="socks5h://127.0.0.1:10808" ALL_PROXY="socks5h://127.0.0.1:10808" http_proxy="socks5h://127.0.0.1:10808" https_proxy="socks5h://127.0.0.1:10808" all_proxy="socks5h://127.0.0.1:10808" NO_PROXY="localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8" no_proxy="localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8" && echo "Zsh proxy ON -> 127.0.0.1:10808"'';
      proxy_off = ''unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy all_proxy NO_PROXY no_proxy && echo "Zsh proxy OFF (direct)"'';
    };

    initContent = lib.mkAfter ''
      BASE_PROMPT="$PROMPT"

      _update_proxy_prompt() {
        if [[ -n "$ZSH_TUN_BYPASS" ]]; then
          PROMPT="%F{yellow}[DIRECT]%f $BASE_PROMPT"
        elif [[ -n "$ALL_PROXY" ]]; then
          PROMPT="%F{magenta}[PROXY]%f $BASE_PROMPT"
        elif ${pkgs.iproute2}/bin/ip route get 1.1.1.1 2>/dev/null | grep -qE 'dev (tun|singbox|xray)'; then
          PROMPT="%F{green}[TUN]%f $BASE_PROMPT"
        else
          PROMPT="$BASE_PROMPT"
        fi
      }

      autoload -Uz add-zsh-hook
      add-zsh-hook precmd _update_proxy_prompt
    '';
  };
}