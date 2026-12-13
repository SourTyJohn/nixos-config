{ config, pkgs, ... }:

# let
#   envFile = "${config.home.homeDirectory}/.config/brave-custom.env";

#   braveWithEnv = pkgs.symlinkJoin {
#     name = "brave-wrapped";
#     paths = [ pkgs.brave ];
#     nativeBuildInputs = [ pkgs.makeWrapper ];
#     postBuild = ''
#       rm -f $out/bin/brave
#       cat << 'EOF' > $out/bin/brave
#       #!/usr/bin/env bash
#       if [ -f "${envFile}" ]; then
#         set -a
#         source "${envFile}"
#         set +a
#       fi

#       ARGS=()
#       if [ -n "$BRAVE_USER_AGENT" ]; then
#         ARGS+=("--user-agent=$BRAVE_USER_AGENT")
#       fi

#       exec "${pkgs.brave}/bin/brave" "''${ARGS[@]}" "$@"
#       EOF
#       chmod +x $out/bin/brave
#     '';
#   };
# in
{
  
  programs.brave = {
    enable = true;
    package = pkgs.brave;

    # Optional: force-install extensions by ID
    extensions = [
      "dgdbdodafgaeifgajaajohkjjgobcgje"  # geo spoof
      # "cjpalhdlnbpafiamejdnhcphjbkeiagm" # uBlock Origin
    ];

    commandLineArgs = [
      "--proxy-server=socks5://127.0.0.1:10808"
      "--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE 127.0.0.1"
      "--force-webrtc-ip-handling-policy=disable_non_proxied_udp"
      # "--user-agent=\"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36\""
    ];
  };
}