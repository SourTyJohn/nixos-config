{
  config,
  pkgs,
  ...
}:
{
  config.home.packages = with pkgs; [ zsh ];

  config.programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      ll = "ls -l";
      update = "sudo nixos-rebuild switch";
      python-shell = "nix develop ~/Documents/nix-config/nixos#default";
      go-shell = "nix develop ~/Documents/nix-config/nixos#golang";
    };
    history.size = 10000;

    zplug = {
      enable = true;
      plugins = [
        { name = "zsh-users/zsh-autosuggestions"; }
        { name = "zsh-users/zsh-syntax-highlighting"; }
      ];
    };

    initContent = ''
      # Visual indicator when Zsh is bypassing TUN
      BASE_PROMPT="$PROMPT"

      _update_tun_prompt() {
        if [[ -n "$ZSH_TUN_BYPASS" ]]; then
          PROMPT="%F{yellow}[DIRECT]%f $BASE_PROMPT"
        elif ${pkgs.iproute2}/bin/ip -o link show type tun up 2>/dev/null | grep -q .; then
          PROMPT="%F{green}[TUN]%f $BASE_PROMPT"
        else
          PROMPT="$BASE_PROMPT"
        fi
      }

      autoload -Uz add-zsh-hook
      add-zsh-hook precmd _update_tun_prompt

      # Toggle TUN bypass ON (enter direct subshell)
      tun_off() {
        if [[ -n "$ZSH_TUN_BYPASS" ]]; then
          echo "Already bypassing TUN."
          return 0
        fi
        sudo ${pkgs.iproute2}/bin/ip netns exec direct \
          sudo -u "$USER" env \
            HOME="$HOME" \
            PATH="$PATH" \
            TERM="$TERM" \
            ZSH_TUN_BYPASS=1 \
            ${pkgs.zsh}/bin/zsh
      }

      # Toggle TUN bypass OFF (exit back to normal TUN-routed shell)
      tun_on() {
        if [[ -n "$ZSH_TUN_BYPASS" ]]; then
          exit 0
        else
          echo "TUN is already active in this shell."
        fi
      }
    '';
  };
  # Ctrl+Left Arrow (move backward a word)
  # bindkey "^[[1;5D" backward-word

  # Ctrl+Right Arrow (move forward a word)
  # bindkey "^[[1;5C" forward-word
}
