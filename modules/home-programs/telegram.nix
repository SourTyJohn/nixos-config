nix
{ config, pkgs, ... }:

let
  socksHost = "127.0.0.1";
  socksPort = "10808";

  proxychainsConf = pkgs.writeText "telegram-proxychains.conf" ''
    strict_chain
    proxy_dns
    remote_dns_subnet 224
    tcp_read_time_out 15000
    tcp_connect_time_out 8000

    [ProxyList]
    socks5 ${socksHost} ${socksPort}
  '';

  telegramWrapped = pkgs.symlinkJoin {
    name = "telegram-desktop-proxychains";
    paths = [ pkgs.telegram-desktop ];
    postBuild = ''
      rm -f $out/bin/Telegram
      cat << 'EOF' > $out/bin/Telegram
      #!/usr/bin/env bash
      exec ${pkgs.proxychains-ng}/bin/proxychains4 -q -f "${proxychainsConf}" \
        "${pkgs.telegram-desktop}/bin/Telegram" "$@"
      EOF
      chmod +x $out/bin/Telegram
    '';
  };
in
{
  home.packages = [
    telegramWrapped
  ];

  # Ensure desktop entries (Albert, Plasma launcher, tg:// links) invoke the wrapped binary
  xdg.desktopEntries."org.telegram.desktop" = {
    name = "Telegram Proxy";
    genericName = "Instant Messenger";
    comment = "Telegram Desktop routed via SOCKS5 proxy";
    exec = "${telegramWrapped}/bin/Telegram -- %u";
    icon = "telegram";
    terminal = false;
    type = "Application";
    categories = [ "Chat" "Network" "InstantMessaging" "Qt" ];
    mimeType = [ "x-scheme-handler/tg" "x-scheme-handler/tonsite" ];
    settings = {
      StartupWMClass = "TelegramDesktop";
      SingleMainWindow = "true";
    };
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/tg" = [ "org.telegram.desktop.desktop" ];
    };
  };
}
