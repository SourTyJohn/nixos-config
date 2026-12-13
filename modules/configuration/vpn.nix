{ config, pkgs, userConfig, ... }:
{
  environment.systemPackages = with pkgs; [
    v2rayn
    xray
  ];

  # Preserve the asset variables that the bash wrapper normally exports
  environment.sessionVariables = {
    V2RAY_LOCATION_ASSET = "${pkgs.xray}/share/v2ray";
    XRAY_LOCATION_ASSET = "${pkgs.xray}/share/v2ray";
  };

  services.v2raya = {
    enable = true;
    cliPackage = pkgs.xray;
    package = pkgs.v2raya.override {
      v2ray = pkgs.xray;
    };
  };

  systemd.tmpfiles.rules = [
    # user symlinks -> point to the capability-wrapped binary
    "d /home/nix/.local/share/v2rayN/bin/xray 0755 nix users -"
    "L+ /home/nix/.local/share/v2rayN/bin/xray/xray - - - - /run/wrappers/bin/xray"
    "L+ /home/nix/.local/share/v2rayN/bin/geoip.dat - - - - ${pkgs.v2ray-geoip}/share/v2ray/geoip.dat"
    "L+ /home/nix/.local/share/v2rayN/bin/geosite.dat - - - - ${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat"

    # root symlinks
    "d /root/.local/share/v2rayN/bin/xray 0755 root root -"
    "L+ /root/.local/share/v2rayN/bin/xray/xray - - - - /run/wrappers/bin/xray"
    "L+ /root/.local/share/v2rayN/bin/geoip.dat - - - - ${pkgs.v2ray-geoip}/share/v2ray/geoip.dat"
    "L+ /root/.local/share/v2rayN/bin/geosite.dat - - - - ${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat"
  ];

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id.indexOf("org.freedesktop.resolve1.") == 0 &&
          subject.user == "${userConfig.home-manager-username}") {
        return polkit.Result.YES;
      }
    });
  '';

  security.wrappers = {
    xray = {
      source = "${pkgs.xray}/bin/.xray-wrapped";
      capabilities = "cap_net_admin,cap_net_raw+ep";
      owner = "root";
      group = "root";
    };
  };

  # brave browser proxy settings
  programs.brave.policies = {
    # Prevent WebRTC from leaking non-proxied / local IPs
    WebRtcIPHandling = "disable_non_proxied_udp";

    # Use system network/VPN routing by default (or set "fixed_servers" + ProxyServer for a local proxy)
    ProxyMode = "system";

    # Disable background leaks / telemetry / extras
    MetricsReportingEnabled = false;
    BraveRewardsDisabled = true;
    BraveWalletDisabled = true;
    TorDisabled = true;

    # ==================================================== COCKIES \ USER AGENT ====================================================
    # 1 = Allow all cookies, 2 = Block all cookies, 4 = Keep cookies only until browser closes
    DefaultCookiesSetting = 4;
    # Block third-party cookies
    BlockThirdPartyCookies = true;
    # Exceptions: allow persistent cookies on specific domains
    CookiesAllowedForUrls = [
      "https://[*.]github.com"
      "https://[*.]nixos.org"
    ];
    # Exceptions: block cookies completely on specific domains
    # CookiesBlockedForUrls = [
    #   "https://[*.]example.com"
    # ];
  };
}