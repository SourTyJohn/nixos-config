{ config, pkgs, userConfig, ... }:

let
  xrayBinaryWrapped = pkgs.xray.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeBinaryWrapper ];
    postFixup = ''
      rm -f $out/bin/xray
      makeBinaryWrapper $out/bin/.xray-wrapped $out/bin/xray \
        --set-default XRAY_LOCATION_ASSET "$out/share/xray"
    '';
  });
in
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
    source = "${xrayBinaryWrapped}/bin/xray";
    capabilities = "cap_net_admin,cap_net_raw+ep";
    owner = "root";
    group = "root";


    # sing-box = {
    #   source = "${pkgs.sing-box}/bin/sing-box";
    #   capabilities = "cap_net_admin,cap_net_raw+ep";
    #   owner = "root";
    #   group = "root";
    # };
  };
}
