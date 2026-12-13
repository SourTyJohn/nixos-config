{ config, pkgs, ... }:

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
      # Quoted so the shell does not expand the "*" glob into folder names
      # (which Brave would then open as file:// URLs on every launch).
      "--host-resolver-rules='MAP * ~NOTFOUND , EXCLUDE 127.0.0.1'"
      "--force-webrtc-ip-handling-policy=disable_non_proxied_udp"
      # "--user-agent=\"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36\""
    ];
  };
}