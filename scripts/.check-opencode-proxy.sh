# Run by writeShellApplication; the package supplies OPENCODE_BINARY and PROXY_URL.
case "${1:-}" in
  --help|-h|--version|-v)
    exec "$OPENCODE_BINARY" "$@"
    ;;
  service|serve|pair)
    echo "Use the unwrapped OpenCode binary for unmanaged servers; this launcher requires a private server." >&2
    exit 1
    ;;
esac

for arg in "$@"; do
  case "$arg" in
    --server|--server=*|--attach|--attach=*)
      echo "This launcher cannot monitor an external OpenCode server." >&2
      exit 1
      ;;
  esac
done

proxy_ready() {
  # Inspect local sockets only: this cannot verify upstream connectivity.
  local listeners endpoint="${PROXY_URL#http://}"
  listeners=$(ss -H -ltn \
    "sport = :${endpoint##*:} and ( src ${endpoint%:*} or src 0.0.0.0 or src [::] )") || return 1
  [[ -n "$listeners" ]]
}

notify() {
  printf 'OpenCode: %s\n' "$1" >&2
  timeout 3 notify-send --app-name=OpenCode --urgency=critical "OpenCode proxy" "$1" || true
}

if ! proxy_ready; then
  notify "Proxy unavailable. Start the local v2rayN listener before launching OpenCode."
  exit 1
fi

unit="opencode-proxy-$$.scope"
watcher=""
runner=""
cleanup() {
  if [[ -n "$watcher" ]]; then
    kill "$watcher" 2>/dev/null || true
    wait "$watcher" 2>/dev/null || true
  fi
  systemctl --user thaw "$unit" 2>/dev/null || true
  systemctl --user stop "$unit" 2>/dev/null || true
  if [[ -n "$runner" ]]; then
    wait "$runner" 2>/dev/null || true
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP

monitor() {
  local paused=false healthy
  while true; do
    if proxy_ready; then
      healthy=true
    else
      healthy=false
    fi

    if [[ "$healthy" == true && "$paused" == true ]]; then
      if systemctl --user thaw "$unit"; then
        paused=false
        notify "Local proxy listener restored. OpenCode resumed."
      fi
    elif [[ "$healthy" == false && "$paused" == false ]]; then
      if systemctl --user is-active --quiet "$unit"; then
        if systemctl --user freeze "$unit"; then
          paused=true
          notify "Local proxy listener lost. OpenCode paused until the listener returns."
        else
          systemctl --user stop "$unit" || true
          notify "Unable to pause OpenCode safely; its scope was stopped."
          return
        fi
      fi
    fi
    sleep 0.25
  done
}

monitor &
watcher=$!

# A scope preserves terminal access and includes the private server and its children.
# The monitor stays outside the scope, so it can thaw it when connectivity returns.
systemd-run --user --scope --quiet --collect --unit="$unit" \
  "$OPENCODE_BINARY" --standalone "$@" <&0 &
runner=$!
wait "$runner"
