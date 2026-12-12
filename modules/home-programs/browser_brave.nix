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

    policies = {
      # Prevent WebRTC from leaking non-proxied / local IPs
      WebRtcIPHandling = "disable_non_proxied_udp";

      # Use system network/VPN routing by default (or set "fixed_servers" + ProxyServer for a local proxy)
      ProxyMode = "system";

      # Disable background leaks / telemetry / extras
      MetricsReportingEnabled = false;
      BraveRewardsDisabled = true;
      BraveWalletDisabled = true;
      TorDisabled = true;
    };
  };
}