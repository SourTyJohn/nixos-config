#!/usr/bin/env bash
# Creates the secret files and SSH material OpenClaw needs, all under /home/nix.
# Run as the nix user: bash scripts/setup-openclaw.sh
set -euo pipefail
umask 077

home="${HOME:?HOME is not set}"
if [[ "$home" != "/home/nix" ]]; then
  echo "Run this as the nix user (HOME is '$home', expected '/home/nix')." >&2
  exit 1
fi

secrets_dir="$home/ollama-agent"
ssh_dir="$home/.ssh"

install -d -m 0700 "$secrets_dir" "$ssh_dir"

# Gateway auth token (random, local only).
if [[ ! -s "$secrets_dir/gateway-token" ]]; then
  od -An -N32 -tx1 /dev/urandom | tr -d ' \n' > "$secrets_dir/gateway-token"
  chmod 0600 "$secrets_dir/gateway-token"
  echo "created $secrets_dir/gateway-token"
else
  echo "kept existing $secrets_dir/gateway-token"
fi

# Telegram bot token (from @BotFather).
if [[ ! -s "$secrets_dir/telegram-bot-token" ]]; then
  read -rsp 'Telegram bot token (from @BotFather): ' bot_token || true
  echo
  bot_token="${bot_token:-}"
  bot_token="${bot_token//[[:space:]]/}"
  if [[ -n "$bot_token" ]]; then
    printf '%s' "$bot_token" > "$secrets_dir/telegram-bot-token"
    chmod 0600 "$secrets_dir/telegram-bot-token"
    echo "created $secrets_dir/telegram-bot-token"
  else
    echo "skipped telegram-bot-token (empty input)"
  fi
else
  echo "kept existing $secrets_dir/telegram-bot-token"
fi

# Telegram numeric user ID (from @userinfobot).
telegram_id=""
if [[ -s "$secrets_dir/telegram-user-id" ]]; then
  telegram_id="$(tr -d '[:space:]' < "$secrets_dir/telegram-user-id")"
  echo "kept existing $secrets_dir/telegram-user-id ($telegram_id)"
else
  printf 'Telegram numeric user ID (from @userinfobot): '
  read -r input || true
  telegram_id="${input:-}"
  telegram_id="${telegram_id//[[:space:]]/}"
  if [[ "$telegram_id" =~ ^[0-9]+$ ]]; then
    printf '%s' "$telegram_id" > "$secrets_dir/telegram-user-id"
    chmod 0600 "$secrets_dir/telegram-user-id"
    echo "created $secrets_dir/telegram-user-id"
  else
    telegram_id=""
    echo "skipped telegram-user-id (expected digits only)"
  fi
fi

# Expose the ID to the gateway via an EnvironmentFile (env substitution).
if [[ -n "$telegram_id" && "$telegram_id" =~ ^[0-9]+$ ]]; then
  printf 'TELEGRAM_USER_ID=%s\n' "$telegram_id" > "$secrets_dir/telegram-user-id.env"
  chmod 0600 "$secrets_dir/telegram-user-id.env"
  echo "wrote $secrets_dir/telegram-user-id.env"
elif [[ -n "$telegram_id" ]]; then
  echo "warning: $secrets_dir/telegram-user-id does not contain a numeric ID; set it and rerun"
fi

# SSH keys used by the sandbox and by the agent's GitHub account.
for key in openclaw_local openclaw_github; do
  if [[ ! -f "$ssh_dir/$key" ]]; then
    ssh-keygen -q -t ed25519 -N "" -C "$key" -f "$ssh_dir/$key"
    echo "created $ssh_dir/$key"
    if [[ "$key" == "openclaw_local" ]]; then
      echo "Put this in users.users.ollama.openssh.authorizedKeys.keys:"
      sed 's/^/     /' "$ssh_dir/openclaw_local.pub"
    fi
  fi
done
chmod 0600 "$ssh_dir/openclaw_local" "$ssh_dir/openclaw_github"

# Host keys: GitHub and the local sshd sandbox endpoint.
if ! ssh-keygen -F github.com -f "$ssh_dir/known_hosts" >/dev/null 2>&1; then
  scanned="$(ssh-keyscan -T 5 -H github.com 2>/dev/null || true)"
  if [[ -n "$scanned" ]]; then
    printf '%s\n' "$scanned" >> "$ssh_dir/known_hosts"
    echo "added github.com to $ssh_dir/known_hosts"
  else
    echo "warning: could not reach github.com for its host key"
  fi
else
  echo "kept existing github.com host key"
fi

if ! ssh-keygen -F 127.0.0.1 -f "$ssh_dir/known_hosts" >/dev/null 2>&1; then
  scanned="$(ssh-keyscan -T 5 -H 127.0.0.1 2>/dev/null || true)"
  if [[ -n "$scanned" ]]; then
    printf '%s\n' "$scanned" >> "$ssh_dir/known_hosts"
    echo "added 127.0.0.1 to $ssh_dir/known_hosts"
  else
    echo "warning: sshd is not reachable on 127.0.0.1; rerun this script after nixos-rebuild switch"
  fi
else
  echo "kept existing 127.0.0.1 host key"
fi

echo
echo "Next steps:"
echo "1. Add this public key to the agent's GitHub account:"
sed 's/^/     /' "$ssh_dir/openclaw_github.pub"
echo "2. Copy the repo tree to /etc/nixos and run: nixos-rebuild switch --flake /etc/nixos#default"
