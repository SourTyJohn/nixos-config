{ inputs, config, pkgs, ... }:

let
  # Steam must reach the network directly: launched from a shell with `proxy_on`
  # it inherits http_proxy/https_proxy (v2rayN's 127.0.0.1:10808). Unset them in
  # the FHS wrapper script, before bwrap is invoked.
  steamNoProxy = pkgs.steam.override {
    extraPreBwrapCmds = "unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY";
  };
in
{
  programs.steam = {
    enable = true;
    package = steamNoProxy;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers

    gamescopeSession.enable = true;
  };
  environment.systemPackages = with pkgs; [
    mangohud
    protonup-ng
  ];
  environment.sessionVariables = {
    STEAM_EXTRA_COMPAT_TOOLS_PATHS =
      "\${HOME}/.steam/root/compatibilitytools.d";
  };
}
