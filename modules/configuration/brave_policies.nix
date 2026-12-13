{ ... }:
{
  programs.brave.policies = {
      # Remove Brave Rewards, Crypto Wallet, Leo AI, VPN, and News
    BraveRewardsDisabled = true;
    BraveWalletDisabled = true;
    BraveVPNDisabled = 1;
    BraveAIChatEnabled = false;
    BraveNewsDisabled = true;
    BraveTalkDisabled = true;

    # Disable telemetry & background bloat
    MetricsReportingEnabled = false;
    UrlKeyedAnonymizedDataCollectionEnabled = false;
    FeedbackSurveysEnabled = false;
    ShoppingListEnabled = false;
    PromotionsEnabled = false;
    TorDisabled = true;

    # Clean New Tab Page & UI defaults
    # Force Brave to open the New Tab page on startup (5 = Open New Tab Page)
    RestoreOnStartup = 5;
    # Clean New Tab Page & UI defaults
    NewTabPageLocation = "chrome://newtab";
    BookmarkBarEnabled = false;
    ShowHomeButton = false;
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;
    PasswordManagerEnabled = false;

    # ==================================================== PROXY \ COCKIES \ USER AGENT ====================================================
    # Prevent WebRTC from leaking non-proxied / local IPs
    WebRtcIPHandling = "disable_non_proxied_udp";
    # Use system network/VPN routing by default (or set "fixed_servers" + ProxyServer for a local proxy)
    ProxyMode = "system";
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
