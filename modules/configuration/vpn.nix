{ config, pkgs, userConfig, ... }:

{
  environment.systemPackages = with pkgs; [
    v2rayn
    xray
    /* hiddify-app */
  ];

  services.v2raya = {
    enable = true;
    cliPackage = pkgs.xray;
    package = pkgs.v2raya.override {
      v2ray = pkgs.xray;
    };
  };

  systemd.tmpfiles.rules = [
    # user symlinks
    "d /home/nix/.local/share/v2rayN/bin/xray 0755 nix users -"
    "L+ /home/nix/.local/share/v2rayN/bin/xray/xray - - - - ${pkgs.xray}/bin/xray"
    "L+ /home/nix/.local/share/v2rayN/bin/geoip.dat - - - - ${pkgs.v2ray-geoip}/share/v2ray/geoip.dat"
    "L+ /home/nix/.local/share/v2rayN/bin/geosite.dat - - - - ${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat"

    # root symlinks
    "d /root/.local/share/v2rayN/bin/xray 0755 root root -"
    "L+ /root/.local/share/v2rayN/bin/xray/xray - - - - ${pkgs.xray}/bin/xray"
    "L+ /root/.local/share/v2rayN/bin/geoip.dat - - - - ${pkgs.v2ray-geoip}/share/v2ray/geoip.dat"
    "L+ /root/.local/share/v2rayN/bin/geosite.dat - - - - ${pkgs.v2ray-domain-list-community}/share/v2ray/geosite.dat"

    /root/.local/share/v2rayN/bin/xray
  ];

  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id.indexOf("org.freedesktop.resolve1.") == 0 &&
          subject.user == "${userConfig.home-manager-username}") {
        return polkit.Result.YES;
      }
    });
  '';
}
